"""Die Daten der gewählten Figur (Umgebungsvariable FIGUR, sonst greta) aus figur_<name>.py."""
import importlib
import os

_daten = importlib.import_module("figur_" + os.environ.get("FIGUR", "greta"))
globals().update({k: v for k, v in vars(_daten).items() if k.isupper()})
__all__ = [k for k in vars(_daten) if k.isupper()]
