"""Mode 1: Build a full-day sunshine timeline for a specific terrace.

Combines horizon profile (urban shadow) with weather data to produce
15-minute time slots from sunrise to sunset.

Supports multiple profiles for establishment grouping: a slot is "sunny"
if ANY terrace in the group is sunny (union semantics).
"""
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

from redis.asyncio import Redis

from app.services.meteo import (
    STRONG_SUN_RADIATION,
    get_hourly_weather,
    weather_status,
    weather_summary,
)
from app.services.shadow import is_sunny
from app.services.sun import get_sun_position, get_sunrise_sunset

PARIS_TZ = ZoneInfo("Europe/Paris")
STEP_MINUTES = 15


def _combined_status(
    sun_altitude: float,
    urban_sunny: bool,
    cloud_cover: int,
    direct_radiation: float | None = None,
) -> str:
    """Determine the combined sun/weather status for a time slot."""
    if sun_altitude <= 0:
        return "nuit"
    if not urban_sunny:
        return "ombre_batiment"
    # A strong direct beam means the sun really hits, even if cloud_cover
    # (which counts thin high cloud) reads high — see meteo.STRONG_SUN_RADIATION.
    if direct_radiation is not None and direct_radiation >= STRONG_SUN_RADIATION:
        return "soleil"
    if cloud_cover > 80:
        return "couvert"
    if cloud_cover > 50:
        return "mitige"
    return "soleil"


def _find_best_window(slots: list[dict]) -> dict | None:
    """Find the longest consecutive 'soleil' streak."""
    best_start = None
    best_len = 0
    cur_start = None
    cur_len = 0

    for slot in slots:
        if slot["status"] in ("soleil", "mitige"):
            if cur_start is None:
                cur_start = slot["time"]
            cur_len += 1
        else:
            if cur_len > best_len:
                best_start = cur_start
                best_len = cur_len
            cur_start = None
            cur_len = 0

    if cur_len > best_len:
        best_start = cur_start
        best_len = cur_len

    if best_start is None or best_len == 0:
        return None

    # Compute end time
    start_h, start_m = map(int, best_start.split(":"))
    end_minutes = start_h * 60 + start_m + best_len * STEP_MINUTES
    end_h, end_m = divmod(end_minutes, 60)

    return {
        "debut": best_start,
        "fin": f"{end_h:02d}:{end_m:02d}",
        "duree_minutes": best_len * STEP_MINUTES,
    }


def _is_any_sunny(
    profiles: list[tuple[list[float], float, float]],
    sun_alt: float,
    sun_azi: float,
) -> bool:
    """Check if ANY terrace in the group is sunny (union semantics)."""
    for profile, _lat, _lon in profiles:
        if is_sunny(profile, sun_alt, sun_azi):
            return True
    return False


async def build_timeline(
    profile: list[float],
    lat: float,
    lon: float,
    target_date: date,
    redis: Redis | None = None,
    lang: str = "fr",
    extra_profiles: list[tuple[list[float], float, float]] | None = None,
) -> dict:
    """Build the full timeline for a terrace on a given date.

    Args:
        profile: Primary terrace horizon profile
        lat, lon: Primary terrace coordinates
        target_date: Date to compute timeline for
        redis: Redis client for weather caching
        lang: Language for weather summary
        extra_profiles: Additional (profile, lat, lon) tuples for sibling
                       terraces. When provided, a slot is "sunny" if ANY
                       terrace is sunny.

    Returns:
        {
            "slots": [{time, sun_altitude, urban_sunny, cloud_cover, status}, ...],
            "meilleur_creneau": {debut, fin, duree_minutes} | null,
            "meteo_resume": str,
        }
    """
    # Build list of all profiles for union check
    all_profiles = [(profile, lat, lon)]
    if extra_profiles:
        all_profiles.extend(extra_profiles)

    # Get weather data (graceful fallback for dates beyond forecast range)
    try:
        weather = await get_hourly_weather(lat, lon, target_date, redis=redis)
    except Exception:
        weather = {}

    # Get sunrise/sunset for time range
    day_dt = datetime(target_date.year, target_date.month, target_date.day, tzinfo=PARIS_TZ)
    sunrise, sunset = get_sunrise_sunset(lat, lon, day_dt)

    # Start 1h before sunrise, end 1h after sunset (clamped to 6-22h)
    start_hour = max(6, sunrise.hour - 1)
    end_hour = min(22, sunset.hour + 1)

    slots = []
    current = datetime(
        target_date.year, target_date.month, target_date.day,
        start_hour, 0, tzinfo=PARIS_TZ,
    )
    end = current.replace(hour=end_hour, minute=0)

    while current <= end:
        sun_alt, sun_azi = get_sun_position(lat, lon, current)

        # Union: sunny if ANY terrace in the group is sunny
        if len(all_profiles) == 1:
            urban_sunny = is_sunny(profile, sun_alt, sun_azi)
        else:
            urban_sunny = _is_any_sunny(all_profiles, sun_alt, sun_azi)

        # Interpolate cloud cover and UV from hourly data
        hour_key = f"{current.hour:02d}:00"
        hour_weather = weather.get(hour_key, {})
        cloud_cover = hour_weather.get("cloud_cover", 0)
        direct_radiation = hour_weather.get("direct_radiation", 0.0)
        uv_index = hour_weather.get("uv_index", 0.0)

        status = _combined_status(sun_alt, urban_sunny, cloud_cover, direct_radiation)

        slots.append({
            "time": current.strftime("%H:%M"),
            "sun_altitude": round(sun_alt, 1),
            "sun_azimuth": round(sun_azi, 1),
            "urban_sunny": urban_sunny,
            "cloud_cover": cloud_cover,
            "uv_index": round(uv_index, 1),
            "status": status,
        })

        current += timedelta(minutes=STEP_MINUTES)

    return {
        "slots": slots,
        "meilleur_creneau": _find_best_window(slots),
        "meteo_resume": weather_summary(weather, lang=lang),
    }
