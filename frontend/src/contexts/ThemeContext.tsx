import { createContext, useContext, useState, type ReactNode } from "react";
import { TOKENS } from "../generated/shared";

export type Mode = "sun" | "shade";

/** Couleurs : source unique dans shared/tokens.json (générées dans ../generated/shared). */
type ThemeTokens = typeof TOKENS.themes.sun;

function toRgba(hex: string, opacity: number): string {
  const n = parseInt(hex.slice(1), 16);
  return `rgba(${(n >> 16) & 255},${(n >> 8) & 255},${n & 255},${opacity})`;
}

function buildTheme(tk: ThemeTokens) {
  return {
    bg: tk.bg, bgCard: tk.bgCard,
    accent: tk.accent, accentLight: tk.accentLight, accentDark: tk.accentDark,
    text: tk.text, textSoft: tk.textSoft, textMuted: tk.textMuted,
    border: tk.border,
    badge: tk.badge, badgeText: tk.badgeText,
    gradient: `linear-gradient(135deg, ${tk.gradientFrom} 0%, ${tk.gradientTo} 100%)`,
    shadow: toRgba(tk.shadowColor, tk.shadowOpacity),
  };
}

export const themes = {
  sun: buildTheme(TOKENS.themes.sun),
  shade: buildTheme(TOKENS.themes.shade),
};

export type Theme = typeof themes.sun;

interface ThemeContextValue {
  mode: Mode;
  setMode: (m: Mode) => void;
  th: Theme;
}

const ThemeContext = createContext<ThemeContextValue | null>(null);

export function ThemeProvider({ children }: { children: ReactNode }) {
  const [mode, setMode] = useState<Mode>("sun");
  const th = themes[mode];
  return (
    <ThemeContext.Provider value={{ mode, setMode, th }}>
      {children}
    </ThemeContext.Provider>
  );
}

export function useTheme() {
  const ctx = useContext(ThemeContext);
  if (!ctx) throw new Error("useTheme must be used within ThemeProvider");
  return ctx;
}
