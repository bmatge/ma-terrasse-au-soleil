import { PLACES, RULES, TOKENS } from "../generated/shared";

export const F = "'Helvetica Neue', Helvetica, Arial, sans-serif";

export const HOURS: string[] = RULES.hours;

export const STYLE_URL = "/tiles/styles/bright";
export const TILE_ORIGIN = "https://tiles.openfreemap.org/";

// Listes et couleurs : source unique dans shared/*.json (voir scripts/gen_shared.py).
export const METRO_STATIONS: string[] = PLACES.metroStations;

// Stations with coords for random KPI on home page
export const KPI_STATIONS: { name: string; lat: number; lon: number }[] = PLACES.kpiStations;

export const PLACE_TYPE_KEYS: Record<string, string> = RULES.placeTypes.labelKeys;

export const STATUS_CONFIG: Record<string, { labelKey: string; color: string; icon: string }> = TOKENS.status;
