// 나만의 바당길 지도의 점 색 설명(범례). 색은 globals.css 의 --color-cat-* 를 그대로 씁니다.
import { MAP_CATEGORIES } from "@/lib/mapCategory";
import { MY_COURSE_TEXT, SAVED_TEXT } from "@/lib/brand";

export function MapLegend() {
  return (
    <ul aria-label={MY_COURSE_TEXT.legendLabel} className="flex flex-wrap gap-x-3 gap-y-1 text-xs text-muted">
      {MAP_CATEGORIES.map((c) => (
        <li key={c.key} className="flex items-center gap-1">
          <span className="inline-block size-2.5 rounded-full" style={{ background: `var(--color-cat-${c.key})` }} aria-hidden="true" />
          {c.label}
        </li>
      ))}
      <li className="flex items-center gap-1 font-semibold text-heart">♥ {SAVED_TEXT.heading}</li>
    </ul>
  );
}
