import { RULES } from "../generated/shared";

/** Normalize raw Google Places types into 3 display categories */
export type PlaceCategory = "restaurant" | "cafe" | "autre";

const TYPE_MAP = RULES.placeTypes.map as Record<string, PlaceCategory>;
const FALLBACK = RULES.placeTypes.fallback as PlaceCategory;

export function normalizePlaceType(raw: string | null | undefined): PlaceCategory | null {
  if (!raw) return null;
  return TYPE_MAP[raw] ?? FALLBACK;
}
