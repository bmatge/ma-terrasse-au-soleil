"""Contrat d'API : les fixtures de shared/fixtures/api doivent suivre les schémas Pydantic.

Ces fixtures sont aussi décodées par les tests Swift de l'app iOS. Si un schéma
gagne ou perd un champ, ce test échoue tant que les fixtures n'ont pas été mises
à jour, ce qui oblige à mettre à jour les clients.
"""
import json
from pathlib import Path

import pytest
from pydantic import BaseModel

from app.schemas.geocode import GeocodeResult
from app.schemas.nearby import NearbyResponse
from app.schemas.terrasse import TerrasseSearchResult
from app.schemas.timeline import TimelineResponse

FIXTURES = Path(__file__).resolve().parents[2] / "shared" / "fixtures" / "api"

NEARBY_STATUSES = {"soleil", "mitige", "couvert", "ombre", "nuit"}
TIMELINE_STATUSES = {"soleil", "mitige", "couvert", "ombre_batiment", "nuit"}
METEO_STATUSES = {"degage", "mitige", "couvert"}


def load(name: str):
    return json.loads((FIXTURES / name).read_text(encoding="utf-8"))


def assert_same_shape(model: BaseModel, raw: dict, path: str = "") -> None:
    """La fixture porte exactement les champs du schéma, à tous les niveaux."""
    expected = set(type(model).model_fields)
    assert set(raw) == expected, f"{path or 'racine'} : {sorted(set(raw) ^ expected)}"
    for name in expected:
        value, raw_value = getattr(model, name), raw[name]
        if isinstance(value, BaseModel):
            assert_same_shape(value, raw_value, f"{path}.{name}")
        elif isinstance(value, list):
            for i, item in enumerate(value):
                if isinstance(item, BaseModel):
                    assert_same_shape(item, raw_value[i], f"{path}.{name}[{i}]")


@pytest.mark.parametrize("name,model", [("search.json", TerrasseSearchResult), ("geocode.json", GeocodeResult)])
def test_list_fixtures_match_schema(name, model):
    rows = load(name)
    assert rows
    for i, raw in enumerate(rows):
        assert_same_shape(model.model_validate(raw), raw, f"[{i}]")


@pytest.mark.parametrize("name", ["nearby_hiver_couvert.json", "nearby_ete.json"])
def test_nearby_fixtures_match_schema(name):
    raw = load(name)
    parsed = NearbyResponse.model_validate(raw)
    assert_same_shape(parsed, raw)
    assert parsed.meteo.status in METEO_STATUSES
    assert {t.status for t in parsed.terrasses} <= NEARBY_STATUSES


@pytest.mark.parametrize("name", ["timeline_hiver_couvert.json", "timeline_ete.json"])
def test_timeline_fixtures_match_schema(name):
    raw = load(name)
    parsed = TimelineResponse.model_validate(raw)
    assert_same_shape(parsed, raw)
    assert {s.status for s in parsed.slots} <= TIMELINE_STATUSES


def test_summer_fixtures_cover_display_cases():
    nearby = NearbyResponse.model_validate(load("nearby_ete.json"))
    assert any(t.soleil_jusqua for t in nearby.terrasses)
    assert any(not t.has_profile for t in nearby.terrasses)
    assert TimelineResponse.model_validate(load("timeline_ete.json")).meilleur_creneau is not None
