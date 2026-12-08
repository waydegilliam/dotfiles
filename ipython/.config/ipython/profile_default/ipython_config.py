# IPython injects get_config when it loads this file.
c = get_config()  # pyrefly: ignore[unknown-name]  # noqa: F821

c.TerminalIPythonApp.display_banner = False
c.InteractiveShell.autocall = 1
c.InteractiveShell.autoindent = False
c.InteractiveShellApp.extensions = ["autoreload"]
c.InteractiveShellApp.exec_lines = ["%autoreload 2"]
c.TerminalInteractiveShell.editing_mode = "vi"
c.AliasManager.user_aliases = [
    ("c", "clear"),
    ("la", "ls -A"),
    ("ll", "eza --long --group --group-directories-first --icons"),
    ("lla", "eza --long --group --group-directories-first --icons --all"),
]
