import builtins
import pprint


def pp(obj: object) -> None:
    pprint.pprint(obj, indent=2, width=120)  # noqa: T203 - interactive pretty-printer


# Make the helper available in every interactive namespace.
builtins.pp = pp  # pyrefly: ignore[missing-attribute]
