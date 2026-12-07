from IPython.terminal.interactiveshell import TerminalInteractiveShell
from prompt_toolkit.enums import DEFAULT_BUFFER
from prompt_toolkit.filters import HasFocus, ViInsertMode
from prompt_toolkit.key_binding import KeyBindings
from prompt_toolkit.key_binding.key_processor import KeyPressEvent
from prompt_toolkit.key_binding.vi_state import InputMode

from IPython import get_ipython

ip = get_ipython()


def switch_to_navigation_mode(event: KeyPressEvent) -> None:
    event.app.vi_state.input_mode = InputMode.NAVIGATION


if isinstance(ip, TerminalInteractiveShell) and ip.pt_app is not None:
    registry = ip.pt_app.key_bindings
    if isinstance(registry, KeyBindings):
        registry.add("j", "k", filter=(HasFocus(DEFAULT_BUFFER) & ViInsertMode()))(switch_to_navigation_mode)
