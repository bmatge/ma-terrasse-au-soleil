from pydantic import BaseModel


class MeteoInfo(BaseModel):
    cloud_cover: int
    status: str
    precipitation_probability: int
    uv_index: float
    # False au-delà des prévisions météo : statuts estimés sans nuages.
    forecast_available: bool = True


class NearbyTerrasse(BaseModel):
    id: int
    nom: str
    nom_commercial: str | None = None
    adresse: str | None
    lat: float
    lon: float
    distance_m: int
    status: str
    soleil_jusqua: str | None
    has_profile: bool = True
    price_level: int | None = None
    place_type: str | None = None
    rating: float | None = None
    user_rating_count: int | None = None
    surface_m2: float | None = None
    terrasse_count: int = 1


class NearbyResponse(BaseModel):
    meteo: MeteoInfo
    terrasses: list[NearbyTerrasse]
