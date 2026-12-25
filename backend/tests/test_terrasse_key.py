"""The daily sync must recognise a terrasse it already stored, SIRET or not."""
import importlib.util
from pathlib import Path

import pytest

CLASSIFY = Path(__file__).resolve().parents[2] / "data" / "classify.py"
if not CLASSIFY.exists():
    pytest.skip("data/ is not next to backend/ here", allow_module_level=True)

spec = importlib.util.spec_from_file_location("classify", CLASSIFY)
classify = importlib.util.module_from_spec(spec)
spec.loader.exec_module(classify)


def test_missing_values_match_whatever_their_form():
    assert classify.terrasse_key(None, None, None) == classify.terrasse_key("", "", "")


def test_distinct_terrasses_keep_distinct_keys():
    a = classify.terrasse_key(None, "1 RUE DE RIVOLI", "TERRASSE OUVERTE")
    b = classify.terrasse_key(None, "2 RUE DE RIVOLI", "TERRASSE OUVERTE")
    c = classify.terrasse_key("12345678900011", "1 RUE DE RIVOLI", "TERRASSE OUVERTE")
    assert len({a, b, c}) == 3
