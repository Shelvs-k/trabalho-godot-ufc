from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime
from enum import Enum
from pathlib import Path
import shutil
import tkinter as tk
from tkinter import filedialog, messagebox, ttk

try:
    from send2trash import send2trash  # type: ignore

    HAS_SEND2TRASH = True
except ImportError:
    HAS_SEND2TRASH = False


class OperationMode(str, Enum):
    DELETE = "exclusao"
    RENAME = "renomeacao"
    ORGANIZE = "organizacao"


class MatchCriterion(str, Enum):
    NAME = "nome"
    EXTENSION = "extensao"
    NAME_AND_EXTENSION = "nome_e_extensao"


@dataclass
class FilterConfig:
    criterion: MatchCriterion = MatchCriterion.EXTENSION
    name_contains: str = ""
    extension: str = ".import"
    recursive: bool = False


@dataclass
class RenameConfig:
    new_base_name: str = ""
    use_counter: bool = True
    start_index: int = 1


@dataclass
class OrganizeRule:
    folder_name: str
    extensions: list[str]


@dataclass
class OrganizeConfig:
    destination_root: Path
    rules: list[OrganizeRule] = field(default_factory=list)


@dataclass
class LogEntry:
    timestamp: str
    mode: str
    target_path: str
    status: str  # "PROCESSADO", "IGNORADO", "ERRO"
    detail: str


@dataclass
class ExecutionSummary:
    found_count: int = 0
    selected_count: int = 0
    processed_count: int = 0
    ignored_count: int = 0
    entries: list[LogEntry] = field(default_factory=list)


def normalize_extension(ext: str) -> str:
    """Normaliza uma extensão para o formato '.ext' em minúsculas."""
    cleaned = ext.strip().lower()
    if not cleaned:
        return ""
    if not cleaned.startswith("."):
        cleaned = f".{cleaned}"
    return cleaned


def default_organize_rules() -> list[OrganizeRule]:
    """Retorna regras padrão de organização por extensão."""
    return [
        OrganizeRule(folder_name="Imagens", extensions=[".png", ".jpg", ".jpeg", ".webp", ".gif"]),
        OrganizeRule(folder_name="Textos", extensions=[".txt", ".md", ".rtf"]),
        OrganizeRule(folder_name="Documentos", extensions=[".pdf", ".docx", ".doc", ".xlsx", ".csv"]),
    ]


class FileManagerService:
    """Camada de lógica de gerenciamento de arquivos, independente da UI."""

    def __init__(self, protected_file: Path | None = None) -> None:
        self.protected_file = (protected_file or Path(__file__)).resolve()
        self.history: list[LogEntry] = []

    @staticmethod
    def resolve_target_folder(folder_input: str | Path | None, fallback_dir: Path) -> Path:
        """Resolve a pasta alvo; se vazia ou inválida, usa a pasta fallback."""
        if folder_input is None:
            return fallback_dir.resolve()
        text = str(folder_input).strip()
        if not text:
            return fallback_dir.resolve()
        candidate = Path(text).expanduser().resolve()
        return candidate if candidate.exists() and candidate.is_dir() else fallback_dir.resolve()

    def _is_protected(self, path: Path) -> bool:
        """Garante que o próprio script nunca seja excluído, renomeado ou movido."""
        try:
            return path.resolve() == self.protected_file
        except OSError:
            return True

    def _matches_filter(self, file_path: Path, flt: FilterConfig) -> bool:
        """Verifica se o arquivo atende aos critérios de nome e/ou extensão."""
        name_term = flt.name_contains.strip().lower()
        ext_term = normalize_extension(flt.extension)
        file_name_lower = file_path.name.lower()
        file_ext_lower = file_path.suffix.lower()

        if flt.criterion == MatchCriterion.NAME:
            return bool(name_term) and (name_term in file_name_lower)
        if flt.criterion == MatchCriterion.EXTENSION:
            return bool(ext_term) and (file_ext_lower == ext_term)
        if flt.criterion == MatchCriterion.NAME_AND_EXTENSION:
            return bool(name_term) and bool(ext_term) and (name_term in file_name_lower) and (file_ext_lower == ext_term)
        return False

    def scan_files(
        self,
        folder: Path,
        mode: OperationMode,
        flt: FilterConfig,
        organize_cfg: OrganizeConfig | None = None,
    ) -> list[Path]:
        """Busca arquivos na pasta (e subpastas se recursivo) de acordo com o modo."""
        iterator = folder.rglob("*") if flt.recursive else folder.glob("*")
        matches: list[Path] = []

        ext_to_folder: dict[str, str] = {}
        if mode == OperationMode.ORGANIZE and organize_cfg:
            for rule in organize_cfg.rules:
                folder_clean = rule.folder_name.strip()
                if not folder_clean:
                    continue
                for raw_ext in rule.extensions:
                    norm_ext = normalize_extension(raw_ext)
                    if norm_ext:
                        ext_to_folder[norm_ext] = folder_clean

        for item in iterator:
            try:
                if not item.is_file():
                    continue
                if self._is_protected(item):
                    continue

                if mode == OperationMode.ORGANIZE:
                    if item.suffix.lower() in ext_to_folder:
                        # Opcionalmente filtra por nome se o usuário preencheu nome_contains
                        name_term = flt.name_contains.strip().lower()
                        if not name_term or (name_term in item.name.lower()):
                            matches.append(item)
                else:
                    if self._matches_filter(item, flt):
                        matches.append(item)
            except OSError:
                continue

        matches.sort(key=lambda p: str(p).lower())
        return matches

    def _record_log(self, mode: OperationMode, target: Path | str, status: str, detail: str) -> LogEntry:
        entry = LogEntry(
            timestamp=datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            mode=mode.value,
            target_path=str(target),
            status=status,
            detail=detail,
        )
        self.history.append(entry)
        return entry

    def execute_delete(
        self,
        files: list[Path],
        total_found: int,
        use_trash: bool,
    ) -> ExecutionSummary:
        """Exclui permanentemente ou envia para a lixeira os arquivos selecionados."""
        summary = ExecutionSummary(found_count=total_found, selected_count=len(files))

        if use_trash and not HAS_SEND2TRASH:
            msg = "Biblioteca 'send2trash' não instalada. Operação cancelada para evitar exclusão permanente indesejada."
            entry = self._record_log(OperationMode.DELETE, "-", "IGNORADO", msg)
            summary.entries.append(entry)
            summary.ignored_count += 1
            return summary

        for file_path in files:
            if self._is_protected(file_path):
                entry = self._record_log(OperationMode.DELETE, file_path, "IGNORADO", "Arquivo protegido (próprio script).")
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            if not file_path.exists():
                entry = self._record_log(OperationMode.DELETE, file_path, "IGNORADO", "Arquivo não encontrado no disco.")
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            try:
                if use_trash:
                    send2trash(str(file_path))
                    entry = self._record_log(OperationMode.DELETE, file_path, "PROCESSADO", "Enviado para a lixeira.")
                else:
                    file_path.unlink()
                    entry = self._record_log(OperationMode.DELETE, file_path, "PROCESSADO", "Excluído permanentemente.")
                summary.entries.append(entry)
                summary.processed_count += 1
            except PermissionError as exc:
                entry = self._record_log(
                    OperationMode.DELETE, file_path, "ERRO", f"Sem permissão ou arquivo em uso: {exc}"
                )
                summary.entries.append(entry)
                summary.ignored_count += 1
            except OSError as exc:
                entry = self._record_log(OperationMode.DELETE, file_path, "ERRO", f"Falha ao excluir: {exc}")
                summary.entries.append(entry)
                summary.ignored_count += 1

        return summary

    def execute_rename(
        self,
        files: list[Path],
        total_found: int,
        rename_cfg: RenameConfig,
    ) -> ExecutionSummary:
        """Renomeia arquivos preservando a extensão original e evitando sobrescritas."""
        summary = ExecutionSummary(found_count=total_found, selected_count=len(files))
        base_name = rename_cfg.new_base_name.strip()

        if not base_name:
            entry = self._record_log(OperationMode.RENAME, "-", "IGNORADO", "Novo nome-base não informado.")
            summary.entries.append(entry)
            summary.ignored_count += len(files)
            return summary

        reserved_targets: set[Path] = set()
        counter = max(0, rename_cfg.start_index)

        for file_path in files:
            if self._is_protected(file_path):
                entry = self._record_log(OperationMode.RENAME, file_path, "IGNORADO", "Arquivo protegido (próprio script).")
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            if not file_path.exists():
                entry = self._record_log(OperationMode.RENAME, file_path, "IGNORADO", "Arquivo não encontrado.")
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            ext = file_path.suffix  # Preserva extensão original (inclusive caso ou ausência)
            parent = file_path.parent

            if rename_cfg.use_counter:
                while True:
                    candidate = parent / f"{base_name}_{counter}{ext}"
                    counter += 1
                    candidate_resolved = candidate.resolve()
                    if candidate_resolved == file_path.resolve():
                        break
                    if not candidate.exists() and candidate_resolved not in reserved_targets:
                        break
                target = candidate
            else:
                target = parent / f"{base_name}{ext}"
                if target.resolve() != file_path.resolve():
                    if target.exists() or target.resolve() in reserved_targets:
                        entry = self._record_log(
                            OperationMode.RENAME,
                            file_path,
                            "IGNORADO",
                            f"Conflito de nome: '{target.name}' já existe (sem sobrescrita).",
                        )
                        summary.entries.append(entry)
                        summary.ignored_count += 1
                        continue

            if target.resolve() == file_path.resolve():
                entry = self._record_log(OperationMode.RENAME, file_path, "IGNORADO", "Nome já corresponde ao destino.")
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            try:
                file_path.rename(target)
                reserved_targets.add(target.resolve())
                entry = self._record_log(
                    OperationMode.RENAME, file_path, "PROCESSADO", f"Renomeado para '{target.name}'."
                )
                summary.entries.append(entry)
                summary.processed_count += 1
            except PermissionError as exc:
                entry = self._record_log(
                    OperationMode.RENAME, file_path, "ERRO", f"Sem permissão ou arquivo em uso: {exc}"
                )
                summary.entries.append(entry)
                summary.ignored_count += 1
            except OSError as exc:
                entry = self._record_log(OperationMode.RENAME, file_path, "ERRO", f"Falha ao renomear: {exc}")
                summary.entries.append(entry)
                summary.ignored_count += 1

        return summary

    def execute_organize(
        self,
        files: list[Path],
        total_found: int,
        organize_cfg: OrganizeConfig,
    ) -> ExecutionSummary:
        """Move arquivos para subpastas na pasta de destino conforme regras de extensão."""
        summary = ExecutionSummary(found_count=total_found, selected_count=len(files))
        dest_root = organize_cfg.destination_root.resolve()

        ext_to_subfolder: dict[str, str] = {}
        for rule in organize_cfg.rules:
            sub = rule.folder_name.strip()
            if not sub:
                continue
            for raw_ext in rule.extensions:
                norm_ext = normalize_extension(raw_ext)
                if norm_ext:
                    ext_to_subfolder[norm_ext] = sub

        for file_path in files:
            if self._is_protected(file_path):
                entry = self._record_log(
                    OperationMode.ORGANIZE, file_path, "IGNORADO", "Arquivo protegido (próprio script)."
                )
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            if not file_path.exists():
                entry = self._record_log(OperationMode.ORGANIZE, file_path, "IGNORADO", "Arquivo não encontrado.")
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            subfolder_name = ext_to_subfolder.get(file_path.suffix.lower())
            if not subfolder_name:
                entry = self._record_log(
                    OperationMode.ORGANIZE,
                    file_path,
                    "IGNORADO",
                    f"Extensão '{file_path.suffix or '(sem extensão)'}' sem regra definida.",
                )
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            target_dir = dest_root / subfolder_name
            target_file = target_dir / file_path.name

            if file_path.resolve() == target_file.resolve():
                entry = self._record_log(
                    OperationMode.ORGANIZE, file_path, "IGNORADO", "Arquivo já está na pasta de destino."
                )
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            if target_file.exists():
                entry = self._record_log(
                    OperationMode.ORGANIZE,
                    file_path,
                    "IGNORADO",
                    f"Conflito: '{target_file}' já existe (sem sobrescrita).",
                )
                summary.entries.append(entry)
                summary.ignored_count += 1
                continue

            try:
                target_dir.mkdir(parents=True, exist_ok=True)
                shutil.move(str(file_path), str(target_file))
                entry = self._record_log(
                    OperationMode.ORGANIZE, file_path, "PROCESSADO", f"Movido para '{target_file}'."
                )
                summary.entries.append(entry)
                summary.processed_count += 1
            except PermissionError as exc:
                entry = self._record_log(
                    OperationMode.ORGANIZE, file_path, "ERRO", f"Sem permissão ou arquivo em uso: {exc}"
                )
                summary.entries.append(entry)
                summary.ignored_count += 1
            except OSError as exc:
                entry = self._record_log(OperationMode.ORGANIZE, file_path, "ERRO", f"Falha ao mover: {exc}")
                summary.entries.append(entry)
                summary.ignored_count += 1

        return summary


class FileManagerApp(tk.Tk):
    """Interface gráfica construída com Tkinter."""

    def __init__(self, script_dir: Path, service: FileManagerService) -> None:
        super().__init__()
        self.script_dir = script_dir.resolve()
        self.service = service

        self.title("Gerenciador de Arquivos — Python")
        self.geometry("980x700")
        self.minsize(840, 580)

        # Estado da interface
        self.folder_var = tk.StringVar(value=str(self.script_dir))
        self.recursive_var = tk.BooleanVar(value=False)
        self.mode_var = tk.StringVar(value=OperationMode.DELETE.value)
        self.criterion_var = tk.StringVar(value=MatchCriterion.EXTENSION.value)
        self.name_filter_var = tk.StringVar(value="")
        self.ext_filter_var = tk.StringVar(value=".import")

        # Opções de Exclusão
        self.use_trash_var = tk.BooleanVar(value=HAS_SEND2TRASH)

        # Opções de Renomeação
        self.new_base_name_var = tk.StringVar(value="")
        self.use_counter_var = tk.BooleanVar(value=True)
        self.start_index_var = tk.StringVar(value="1")

        # Opções de Organização
        self.dest_folder_var = tk.StringVar(value=str(self.script_dir))
        self.organize_rules: list[OrganizeRule] = default_organize_rules()

        # Mapeamento item IID do Treeview -> (Path, bool selecionado)
        self.scanned_items: dict[str, tuple[Path, bool]] = {}

        self._build_ui()
        self._on_mode_changed()
        self._refresh_rules_list()
        self.scan_and_populate()

    def _build_ui(self) -> None:
        main_frame = ttk.Frame(self, padding=12)
        main_frame.pack(fill=tk.BOTH, expand=True)

        # 1. Seleção de Pasta e Recursividade
        folder_frame = ttk.LabelFrame(main_frame, text="1. Pasta de Origem e Busca", padding=10)
        folder_frame.pack(fill=tk.X, pady=(0, 8))

        ttk.Label(folder_frame, text="Pasta:").grid(row=0, column=0, sticky=tk.W, padx=(0, 6))
        folder_entry = ttk.Entry(folder_frame, textvariable=self.folder_var)
        folder_entry.grid(row=0, column=1, sticky=tk.EW, padx=(0, 6))

        ttk.Button(folder_frame, text="Escolher Pasta...", command=self._choose_source_folder).grid(
            row=0, column=2, padx=(0, 6)
        )
        ttk.Button(folder_frame, text="Usar Pasta do Script", command=self._reset_to_script_folder).grid(
            row=0, column=3
        )

        ttk.Checkbutton(
            folder_frame,
            text="Buscar recursivamente em subpastas",
            variable=self.recursive_var,
            command=self.scan_and_populate,
        ).grid(row=1, column=1, sticky=tk.W, pady=(6, 0))

        folder_frame.columnconfigure(1, weight=1)

        # 2. Modo de Operação e Critérios
        mode_frame = ttk.LabelFrame(main_frame, text="2. Modo de Operação e Critérios", padding=10)
        mode_frame.pack(fill=tk.X, pady=(0, 8))

        modes_row = ttk.Frame(mode_frame)
        modes_row.pack(fill=tk.X, pady=(0, 8))

        for label, val in [
            ("Modo Exclusão", OperationMode.DELETE.value),
            ("Modo Renomeação", OperationMode.RENAME.value),
            ("Modo Organização", OperationMode.ORGANIZE.value),
        ]:
            ttk.Radiobutton(
                modes_row,
                text=label,
                value=val,
                variable=self.mode_var,
                command=self._on_mode_changed,
            ).pack(side=tk.LEFT, padx=(0, 18))

        # Critérios de correspondência (Nome / Extensão / Ambos)
        crit_row = ttk.Frame(mode_frame)
        crit_row.pack(fill=tk.X, pady=(0, 8))

        ttk.Label(crit_row, text="Critério:").pack(side=tk.LEFT, padx=(0, 6))
        for label, val in [
            ("Por nome", MatchCriterion.NAME.value),
            ("Por extensão", MatchCriterion.EXTENSION.value),
            ("Nome e extensão", MatchCriterion.NAME_AND_EXTENSION.value),
        ]:
            ttk.Radiobutton(
                crit_row,
                text=label,
                value=val,
                variable=self.criterion_var,
                command=self._on_criterion_changed,
            ).pack(side=tk.LEFT, padx=(0, 12))

        ttk.Label(crit_row, text="Contém no nome:").pack(side=tk.LEFT, padx=(10, 4))
        self.name_entry = ttk.Entry(crit_row, textvariable=self.name_filter_var, width=18)
        self.name_entry.pack(side=tk.LEFT, padx=(0, 10))

        ttk.Label(crit_row, text="Extensão:").pack(side=tk.LEFT, padx=(0, 4))
        self.ext_entry = ttk.Entry(crit_row, textvariable=self.ext_filter_var, width=10)
        self.ext_entry.pack(side=tk.LEFT, padx=(0, 10))

        ttk.Button(crit_row, text="Buscar Arquivos", command=self.scan_and_populate).pack(side=tk.LEFT)

        # Painéis específicos por modo
        self.mode_options_container = ttk.Frame(mode_frame)
        self.mode_options_container.pack(fill=tk.X)

        # Opções Exclusão
        self.delete_panel = ttk.Frame(self.mode_options_container)
        trash_text = "Enviar para a lixeira (em vez de excluir permanentemente)"
        if not HAS_SEND2TRASH:
            trash_text += " [instale 'send2trash' para habilitar]"
        self.trash_check = ttk.Checkbutton(
            self.delete_panel,
            text=trash_text,
            variable=self.use_trash_var,
            state=tk.NORMAL if HAS_SEND2TRASH else tk.DISABLED,
        )
        self.trash_check.pack(anchor=tk.W)

        # Opções Renomeação
        self.rename_panel = ttk.Frame(self.mode_options_container)
        ttk.Label(self.rename_panel, text="Novo nome-base:").pack(side=tk.LEFT, padx=(0, 6))
        ttk.Entry(self.rename_panel, textvariable=self.new_base_name_var, width=24).pack(side=tk.LEFT, padx=(0, 14))
        ttk.Checkbutton(
            self.rename_panel,
            text="Adicionar sufixo numérico incremental",
            variable=self.use_counter_var,
        ).pack(side=tk.LEFT, padx=(0, 10))
        ttk.Label(self.rename_panel, text="Número inicial:").pack(side=tk.LEFT, padx=(0, 4))
        ttk.Entry(self.rename_panel, textvariable=self.start_index_var, width=6).pack(side=tk.LEFT)

        # Opções Organização
        self.organize_panel = ttk.Frame(self.mode_options_container)
        org_dest_row = ttk.Frame(self.organize_panel)
        org_dest_row.pack(fill=tk.X, pady=(0, 6))
        ttk.Label(org_dest_row, text="Pasta destino:").pack(side=tk.LEFT, padx=(0, 6))
        ttk.Entry(org_dest_row, textvariable=self.dest_folder_var).pack(side=tk.LEFT, fill=tk.X, expand=True, padx=(0, 6))
        ttk.Button(org_dest_row, text="Escolher Destino...", command=self._choose_dest_folder).pack(side=tk.LEFT)

        org_rules_row = ttk.Frame(self.organize_panel)
        org_rules_row.pack(fill=tk.X)
        self.rules_listbox = tk.Listbox(org_rules_row, height=3)
        self.rules_listbox.pack(side=tk.LEFT, fill=tk.X, expand=True, padx=(0, 8))

        rules_btns = ttk.Frame(org_rules_row)
        rules_btns.pack(side=tk.LEFT)
        ttk.Button(rules_btns, text="Adicionar Regra", command=self._add_rule_dialog).pack(fill=tk.X, pady=(0, 4))
        ttk.Button(rules_btns, text="Remover Regra", command=self._remove_selected_rule).pack(fill=tk.X)

        # 3. Área central com Abas: Pré-visualização/Seleção e Histórico
        notebook = ttk.Notebook(main_frame)
        notebook.pack(fill=tk.BOTH, expand=True, pady=(0, 8))

        preview_tab = ttk.Frame(notebook, padding=8)
        history_tab = ttk.Frame(notebook, padding=8)
        notebook.add(preview_tab, text="Arquivos Encontrados (Pré-visualização)")
        notebook.add(history_tab, text="Histórico e Logs")

        sel_toolbar = ttk.Frame(preview_tab)
        sel_toolbar.pack(fill=tk.X, pady=(0, 6))
        ttk.Button(sel_toolbar, text="Marcar Todos", command=self._select_all).pack(side=tk.LEFT, padx=(0, 6))
        ttk.Button(sel_toolbar, text="Desmarcar Todos", command=self._deselect_all).pack(side=tk.LEFT, padx=(0, 6))
        ttk.Button(sel_toolbar, text="Alternar Selecionado", command=self._toggle_focused_item).pack(side=tk.LEFT)

        self.selection_summary_label = ttk.Label(sel_toolbar, text="0 arquivos encontrados | 0 selecionados")
        self.selection_summary_label.pack(side=tk.RIGHT)

        columns = ("selecionado", "arquivo", "caminho")
        self.tree = ttk.Treeview(preview_tab, columns=columns, show="headings", selectmode="browse")
        self.tree.heading("selecionado", text="Afetado")
        self.tree.heading("arquivo", text="Nome do Arquivo")
        self.tree.heading("caminho", text="Caminho Completo")
        self.tree.column("selecionado", width=80, anchor=tk.CENTER, stretch=False)
        self.tree.column("arquivo", width=240, anchor=tk.W)
        self.tree.column("caminho", width=560, anchor=tk.W)

        tree_scroll = ttk.Scrollbar(preview_tab, orient=tk.VERTICAL, command=self.tree.yview)
        self.tree.configure(yscrollcommand=tree_scroll.set)
        self.tree.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        tree_scroll.pack(side=tk.RIGHT, fill=tk.Y)

        self.tree.bind("<Double-1>", lambda _e: self._toggle_focused_item())
        self.tree.bind("<space>", lambda _e: self._toggle_focused_item())

        # Aba Histórico
        self.history_text = tk.Text(history_tab, wrap=tk.WORD, state=tk.DISABLED, height=12)
        hist_scroll = ttk.Scrollbar(history_tab, orient=tk.VERTICAL, command=self.history_text.yview)
        self.history_text.configure(yscrollcommand=hist_scroll.set)
        self.history_text.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        hist_scroll.pack(side=tk.RIGHT, fill=tk.Y)

        # 4. Rodapé de Execução e Status
        bottom_bar = ttk.Frame(main_frame)
        bottom_bar.pack(fill=tk.X)

        self.status_label = ttk.Label(bottom_bar, text="Pronto.")
        self.status_label.pack(side=tk.LEFT)

        ttk.Button(bottom_bar, text="Executar Operação", command=self.run_operation).pack(side=tk.RIGHT)

    def _choose_source_folder(self) -> None:
        selected = filedialog.askdirectory(initialdir=self.folder_var.get() or str(self.script_dir))
        if selected:
            self.folder_var.set(selected)
            self.scan_and_populate()

    def _reset_to_script_folder(self) -> None:
        self.folder_var.set(str(self.script_dir))
        self.scan_and_populate()

    def _choose_dest_folder(self) -> None:
        selected = filedialog.askdirectory(initialdir=self.dest_folder_var.get() or str(self.script_dir))
        if selected:
            self.dest_folder_var.set(selected)

    def _refresh_rules_list(self) -> None:
        self.rules_listbox.delete(0, tk.END)
        for rule in self.organize_rules:
            exts = ", ".join(rule.extensions)
            self.rules_listbox.insert(tk.END, f"{rule.folder_name}  <-  {exts}")

    def _add_rule_dialog(self) -> None:
        dialog = tk.Toplevel(self)
        dialog.title("Nova Regra de Organização")
        dialog.geometry("380x150")
        dialog.transient(self)
        dialog.grab_set()

        ttk.Label(dialog, text="Nome da subpasta (ex.: Imagens):").pack(anchor=tk.W, padx=12, pady=(12, 2))
        folder_entry = ttk.Entry(dialog)
        folder_entry.pack(fill=tk.X, padx=12)

        ttk.Label(dialog, text="Extensões separadas por vírgula (ex.: .png, .jpg):").pack(
            anchor=tk.W, padx=12, pady=(8, 2)
        )
        exts_entry = ttk.Entry(dialog)
        exts_entry.pack(fill=tk.X, padx=12)
        folder_entry.focus_set()

        def save_rule() -> None:
            folder_name = folder_entry.get().strip()
            raw_exts = [normalize_extension(x) for x in exts_entry.get().split(",") if normalize_extension(x)]
            if not folder_name or not raw_exts:
                messagebox.showwarning("Dados incompletos", "Informe o nome da subpasta e ao menos uma extensão.", parent=dialog)
                return
            self.organize_rules.append(OrganizeRule(folder_name=folder_name, extensions=raw_exts))
            self._refresh_rules_list()
            self.scan_and_populate()
            dialog.destroy()

        ttk.Button(dialog, text="Salvar Regra", command=save_rule).pack(pady=12)

    def _remove_selected_rule(self) -> None:
        selection = self.rules_listbox.curselection()
        if not selection:
            return
        idx = selection[0]
        if 0 <= idx < len(self.organize_rules):
            self.organize_rules.pop(idx)
            self._refresh_rules_list()
            self.scan_and_populate()

    def _on_mode_changed(self) -> None:
        for widget in (self.delete_panel, self.rename_panel, self.organize_panel):
            widget.pack_forget()

        mode = OperationMode(self.mode_var.get())
        if mode == OperationMode.DELETE:
            self.delete_panel.pack(fill=tk.X, pady=(4, 0))
            self._set_criterion_controls_enabled(True)
        elif mode == OperationMode.RENAME:
            self.rename_panel.pack(fill=tk.X, pady=(4, 0))
            self._set_criterion_controls_enabled(True)
        elif mode == OperationMode.ORGANIZE:
            self.organize_panel.pack(fill=tk.X, pady=(4, 0))
            # No modo organização, as extensões vêm das regras; nome é filtro opcional
            self._set_criterion_controls_enabled(False)

        self.scan_and_populate()

    def _set_criterion_controls_enabled(self, enabled: bool) -> None:
        state = tk.NORMAL if enabled else tk.DISABLED
        self.name_entry.configure(state=tk.NORMAL)
        self.ext_entry.configure(state=state)

    def _on_criterion_changed(self) -> None:
        self.scan_and_populate()

    def _build_filter_config(self) -> FilterConfig:
        return FilterConfig(
            criterion=MatchCriterion(self.criterion_var.get()),
            name_contains=self.name_filter_var.get(),
            extension=self.ext_filter_var.get(),
            recursive=self.recursive_var.get(),
        )

    def _build_organize_config(self) -> OrganizeConfig:
        dest = self.service.resolve_target_folder(self.dest_folder_var.get(), self.script_dir)
        return OrganizeConfig(destination_root=dest, rules=list(self.organize_rules))

    def scan_and_populate(self) -> None:
        """Busca arquivos com base nas configurações atuais e atualiza a lista."""
        folder = self.service.resolve_target_folder(self.folder_var.get(), self.script_dir)
        self.folder_var.set(str(folder))

        mode = OperationMode(self.mode_var.get())
        flt = self._build_filter_config()
        org_cfg = self._build_organize_config() if mode == OperationMode.ORGANIZE else None

        found = self.service.scan_files(folder, mode, flt, org_cfg)

        for iid in self.tree.get_children():
            self.tree.delete(iid)
        self.scanned_items.clear()

        for idx, file_path in enumerate(found):
            iid = f"item_{idx}"
            self.scanned_items[iid] = (file_path, True)
            self.tree.insert("", tk.END, iid=iid, values=("[X] Sim", file_path.name, str(file_path)))

        self._update_selection_summary()
        if not found:
            self.status_label.configure(text="Nenhuma correspondência encontrada com os critérios atuais.")
        else:
            self.status_label.configure(text=f"{len(found)} arquivo(s) encontrado(s). Revise a lista antes de executar.")

    def _update_selection_summary(self) -> None:
        total = len(self.scanned_items)
        selected = sum(1 for _, is_sel in self.scanned_items.values() if is_sel)
        self.selection_summary_label.configure(text=f"{total} arquivo(s) encontrado(s) | {selected} selecionado(s)")

    def _set_all_selection(self, selected: bool) -> None:
        mark = "[X] Sim" if selected else "[ ] Não"
        for iid, (path, _) in self.scanned_items.items():
            self.scanned_items[iid] = (path, selected)
            self.tree.item(iid, values=(mark, path.name, str(path)))
        self._update_selection_summary()

    def _select_all(self) -> None:
        self._set_all_selection(True)

    def _deselect_all(self) -> None:
        self._set_all_selection(False)

    def _toggle_focused_item(self) -> None:
        focused = self.tree.focus()
        if not focused or focused not in self.scanned_items:
            return
        path, current = self.scanned_items[focused]
        new_state = not current
        self.scanned_items[focused] = (path, new_state)
        mark = "[X] Sim" if new_state else "[ ] Não"
        self.tree.item(focused, values=(mark, path.name, str(path)))
        self._update_selection_summary()

    def _get_selected_files(self) -> list[Path]:
        return [path for path, is_sel in self.scanned_items.values() if is_sel]

    def run_operation(self) -> None:
        """Valida, exibe pré-visualização/confirmação e executa o modo escolhido."""
        selected_files = self._get_selected_files()
        total_found = len(self.scanned_items)

        if not selected_files:
            messagebox.showinfo(
                "Nada a executar",
                "Nenhuma correspondência encontrada ou nenhum arquivo marcado na lista.",
            )
            return

        mode = OperationMode(self.mode_var.get())

        # Validações específicas antes de confirmar
        if mode == OperationMode.RENAME:
            if not self.new_base_name_var.get().strip():
                messagebox.showwarning("Nome inválido", "Informe o novo nome-base para renomeação.")
                return
            try:
                start_idx = int(self.start_index_var.get().strip())
                if start_idx < 0:
                    raise ValueError
            except ValueError:
                messagebox.showwarning("Número inicial inválido", "Informe um número inicial inteiro (>= 0).")
                return
        elif mode == OperationMode.ORGANIZE:
            if not self.organize_rules:
                messagebox.showwarning("Sem regras", "Adicione ao menos uma regra de extensão para organizar.")
                return

        preview_sample = "\n".join(f"• {p.name}" for p in selected_files[:10])
        extra = f"\n... e mais {len(selected_files) - 10} arquivo(s)." if len(selected_files) > 10 else ""

        action_desc = {
            OperationMode.DELETE: "LIXEIRA" if self.use_trash_var.get() else "EXCLUSÃO PERMANENTE",
            OperationMode.RENAME: "RENOMEAÇÃO EM MASSA",
            OperationMode.ORGANIZE: "ORGANIZAÇÃO EM SUBPASTAS",
        }[mode]

        confirmed = messagebox.askyesno(
            "Confirmar Operação",
            f"Modo: {action_desc}\n"
            f"Arquivos selecionados: {len(selected_files)}\n\n"
            f"Prévia:\n{preview_sample}{extra}\n\n"
            f"Deseja prosseguir?",
        )
        if not confirmed:
            self.status_label.configure(text="Operação cancelada pelo usuário.")
            return

        if mode == OperationMode.DELETE:
            summary = self.service.execute_delete(
                files=selected_files,
                total_found=total_found,
                use_trash=self.use_trash_var.get(),
            )
        elif mode == OperationMode.RENAME:
            rename_cfg = RenameConfig(
                new_base_name=self.new_base_name_var.get().strip(),
                use_counter=self.use_counter_var.get(),
                start_index=int(self.start_index_var.get().strip()),
            )
            summary = self.service.execute_rename(
                files=selected_files,
                total_found=total_found,
                rename_cfg=rename_cfg,
            )
        else:
            org_cfg = self._build_organize_config()
            summary = self.service.execute_organize(
                files=selected_files,
                total_found=total_found,
                organize_cfg=org_cfg,
            )

        self._append_history(summary)
        self.scan_and_populate()

        result_msg = (
            f"Operação concluída!\n\n"
            f"Encontrados: {summary.found_count}\n"
            f"Selecionados: {summary.selected_count}\n"
            f"Processados: {summary.processed_count}\n"
            f"Ignorados / Erros: {summary.ignored_count}"
        )
        self.status_label.configure(
            text=f"Concluído: {summary.processed_count} processado(s), {summary.ignored_count} ignorado(s)/erro(s)."
        )
        messagebox.showinfo("Resumo da Execução", result_msg)

    def _append_history(self, summary: ExecutionSummary) -> None:
        self.history_text.configure(state=tk.NORMAL)
        for entry in summary.entries:
            line = (
                f"[{entry.timestamp}] [{entry.mode.upper()}] [{entry.status}] "
                f"{entry.target_path} -> {entry.detail}\n"
            )
            self.history_text.insert(tk.END, line)
        self.history_text.see(tk.END)
        self.history_text.configure(state=tk.DISABLED)


def main() -> None:
    script_path = Path(__file__).resolve()
    script_dir = script_path.parent
    service = FileManagerService(protected_file=script_path)
    app = FileManagerApp(script_dir=script_dir, service=service)
    app.mainloop()


if __name__ == "__main__":
    main()