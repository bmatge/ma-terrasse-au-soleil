import { useTranslation } from "react-i18next";
import { F, STATUS_CONFIG } from "../lib/constants";
import { RULES, TOKENS } from "../generated/shared";

export default function StatusBadge({ status }: { status: string }) {
  const { t } = useTranslation();
  const cfg = STATUS_CONFIG[status] || STATUS_CONFIG[RULES.fallbackStatus];
  return (
    <span style={{
      fontSize: 12, fontWeight: 600, padding: "3px 10px", borderRadius: 100, fontFamily: F,
      color: cfg.color, background: cfg.icon === "sun" ? TOKENS.statusBadgeBackground.sun : TOKENS.statusBadgeBackground.shade,
    }}>
      {t(cfg.labelKey)}
    </span>
  );
}
