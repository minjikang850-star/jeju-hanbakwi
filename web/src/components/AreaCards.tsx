// "권역별로 둘러보기" — 권역마다 대표 사진 카드. 누르면 그 권역만 거르고, 다시 누르면 풉니다.
import Image from "next/image";
import { COAST_AREAS, type CoastArea, type CoastPlace } from "@/lib/coast";

type Props = {
  covers: Record<CoastArea, CoastPlace | null>;
  counts: Record<CoastArea, number>;
  selected: CoastArea | null;
  onToggle: (area: CoastArea) => void;
};

export function AreaCards({ covers, counts, selected, onToggle }: Props) {
  return (
    <ul className="no-scrollbar -mx-4 flex snap-x gap-3 overflow-x-auto px-4 pb-1 md:mx-0 md:grid md:grid-cols-4 md:px-0">
      {COAST_AREAS.map((area) => {
        const image = covers[area]?.image;
        const active = selected === area;
        return (
          <li key={area} className="w-40 shrink-0 snap-start md:w-auto">
            <button
              type="button"
              onClick={() => onToggle(area)}
              aria-pressed={active}
              className={`relative block aspect-[4/3] w-full overflow-hidden rounded-card bg-linear-to-br from-secondary to-ink text-left text-white transition ${
                active ? "ring-4 ring-primary ring-offset-2" : "hover:opacity-95"
              }`}
            >
              {image && <Image src={image.src} alt="" fill sizes="(min-width: 768px) 25vw, 160px" className="object-cover" />}
              <span className="absolute inset-0 bg-linear-to-t from-ink/80 via-ink/10 to-transparent" aria-hidden="true" />
              <span className="absolute bottom-3 left-3">
                <span className="block text-lg font-extrabold">{area}</span>
                <span className="block text-xs text-white/85">{counts[area]}곳</span>
              </span>
            </button>
          </li>
        );
      })}
    </ul>
  );
}
