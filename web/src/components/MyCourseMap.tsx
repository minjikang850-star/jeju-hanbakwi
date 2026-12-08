"use client";

// 나만의 바당길 지도(Leaflet). 브라우저에서만 동작하므로 MyCourseMapView 를 통해 불러옵니다.
// 모든 장소를 종류별 색 점으로 보여 주고, 코스에 넣은 곳은 순서 번호 핀으로 바꿔 선으로 잇습니다.
// 점이나 핀을 누르면 사진·소개가 있는 말풍선이 뜨고, 거기서 코스에 넣거나 빼거나 상세로 갑니다. 커서를 올리면 장소 이름이 바로 보입니다(Tooltip).
// 마우스 휠로 확대·축소합니다.
import "leaflet/dist/leaflet.css";
import L from "leaflet";
import Link from "next/link";
import { useEffect } from "react";
import { MapContainer, Marker, Polyline, Popup, TileLayer, Tooltip, useMap } from "react-leaflet";
import { SpotImage } from "./SpotImage";
import { badgeOf, type CoastPlace } from "@/lib/coast";
import { MAP_CATEGORIES, mapCategoryOf } from "@/lib/mapCategory";
import type { CourseStop } from "@/lib/course";
import { MY_COURSE_TEXT, SAVED_TEXT } from "@/lib/brand";

type Props = {
  places: CoastPlace[];
  stops: CourseStop[];
  roadPath: [number, number][] | null; // 실제 도로 선. 없으면 점선으로 잇습니다.
  active: number | null; // 목록에서 고른 장소 번호(id) — 지도가 그곳으로 옮겨 갑니다
  full: boolean; // 코스가 꽉 찼는지
  savedIds: number[]; // 찜한 곳(♥) — 아직 코스에 없으면 점 대신 하트로
  fitKey: number; // 공유 링크·저장한 코스를 열 때마다 1씩 늘어, 그 코스에 맞춰 보여 줍니다 (0 이면 섬 전체)
  onToggle: (id: number) => void;
};

const isMeal = (p: CoastPlace) => p.kind === "맛집";

// 지도 핀 모양은 globals.css 의 .course-pin / .pick-dot / .pick-heart
function pinIcon(no: number, meal: boolean, active: boolean) {
  return L.divIcon({
    className: "",
    html: `<div class="course-pin${meal ? " is-meal" : ""}${active ? " is-active" : ""}">${no}</div>`,
    iconSize: [30, 30],
    iconAnchor: [15, 15],
    popupAnchor: [0, -16],
  });
}
// 종류마다 한 번만 만들어 둡니다. (장소 수백 곳이 같은 아이콘을 나눠 씀)
const dotIcons = Object.fromEntries(
  MAP_CATEGORIES.map(({ key }) => [
    key,
    L.divIcon({ className: "", html: `<div class="pick-dot cat-${key}"></div>`, iconSize: [16, 16], iconAnchor: [8, 8], popupAnchor: [0, -8] }),
  ]),
);

// 처음에는 섬 전체(모든 장소)가, 공유 링크로 열었으면 그 코스가 화면에 들어오게 맞춥니다.
// 고르는 중에는 맞추지 않습니다. (점을 누를 때마다 지도가 움직이면 고르기 어려워서)
function FitStart({ places, stops, fitKey }: { places: CoastPlace[]; stops: CourseStop[]; fitKey: number }) {
  const map = useMap();
  useEffect(() => {
    const target = fitKey > 0 && stops.length > 0 ? stops.map((s) => s.place) : places;
    if (target.length === 0) return;
    map.fitBounds(
      target.map((p) => [p.lat, p.lng] as [number, number]),
      { padding: [30, 30], maxZoom: 12 },
    );
    // 코스를 열었을 때(fitKey 가 바뀔 때)만 다시 맞춥니다.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [map, fitKey]);
  return null;
}

// 찜한 곳: 동그라미 없이 하트 모양만. 흰 테두리를 둘러 바다·도로 위에서도 또렷하게 보입니다.
const HEART_SVG =
  '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 21s-7.5-4.6-9.6-9.2C.9 8.5 2.9 4.5 6.6 4.5c2.2 0 3.6 1.2 5.4 3.1 1.8-1.9 3.2-3.1 5.4-3.1 3.7 0 5.7 4 4.2 7.3C19.5 16.4 12 21 12 21z" fill="currentColor" stroke="#fff" stroke-width="2" stroke-linejoin="round"/></svg>';
const heartIcon = L.divIcon({ className: "", html: `<div class="pick-heart">${HEART_SVG}</div>`, iconSize: [26, 26], iconAnchor: [13, 13], popupAnchor: [0, -13] });

// 목록에서 장소를 누르면 지도를 그곳으로 옮깁니다.
function FlyTo({ places, active }: { places: CoastPlace[]; active: number | null }) {
  const map = useMap();
  useEffect(() => {
    const target = places.find((p) => p.id === active);
    if (target) map.flyTo([target.lat, target.lng], Math.max(map.getZoom(), 12), { duration: 0.6 });
  }, [map, places, active]);
  return null;
}

function PlacePopup({ place, no, full, saved, onToggle }: { place: CoastPlace; no: number | null; full: boolean; saved: boolean; onToggle: (id: number) => void }) {
  const map = useMap();
  const picked = no !== null;
  return (
    <Popup minWidth={220} maxWidth={240}>
      {/* Leaflet 이 말풍선 안 <p> 에 큰 위아래 여백을 주어서 div 로 씁니다. */}
      <div className="w-[220px] space-y-1.5 font-sans text-ink">
        <SpotImage imageUrl={place.image?.src ?? null} title={place.title} tags={place.tags} className="h-24 w-full rounded-lg" />
        <div className="flex items-center gap-1.5 text-xs text-muted">
          <span className="inline-block size-2.5 rounded-full" style={{ background: `var(--color-cat-${mapCategoryOf(place)})` }} aria-hidden="true" />
          {badgeOf(place)} · {place.area}
          {saved && <span className="font-bold text-heart">♥ {SAVED_TEXT.heading}</span>}
        </div>
        <div className="truncate text-sm font-bold">
          {picked && `${no}. `}
          {place.title}
        </div>
        {place.one_liner && <div className="line-clamp-2 text-xs text-muted">{place.one_liner}</div>}
        {place.tags.length > 0 && (
          <div className="truncate text-xs text-secondary">{place.tags.slice(0, 3).map((t) => `#${t}`).join(" ")}</div>
        )}
        <div className="flex items-center gap-2 pt-1">
          {!picked && full ? (
            <span className="text-xs font-semibold">{MY_COURSE_TEXT.full}</span>
          ) : (
            <button
              type="button"
              onClick={() => {
                onToggle(place.id);
                map.closePopup();
              }}
              className={`rounded-pill px-3 py-1.5 text-xs font-bold ${picked ? "border border-line bg-surface text-ink" : "bg-primary text-white"}`}
            >
              {picked ? MY_COURSE_TEXT.remove : `+ ${MY_COURSE_TEXT.add}`}
            </button>
          )}
          <Link href={`/coast/${place.id}`} className="text-xs font-semibold text-secondary! underline">
            {MY_COURSE_TEXT.detail}
          </Link>
        </div>
      </div>
    </Popup>
  );
}

export default function MyCourseMap({ places, stops, roadPath, active, full, savedIds, fitKey, onToggle }: Props) {
  const order = new Map(stops.map((s, i) => [s.place.id, i + 1]));
  const saved = new Set(savedIds);
  const line = roadPath ?? stops.map((s) => [s.place.lat, s.place.lng] as [number, number]);

  return (
    <MapContainer center={[33.38, 126.55]} zoom={10} scrollWheelZoom className="z-0 h-full w-full">
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
        url="https://tile.openstreetmap.org/{z}/{x}/{y}.png"
      />
      <FitStart places={places} stops={stops} fitKey={fitKey} />
      <FlyTo places={places} active={active} />

      {/* 도로 선은 실선, 없으면 순서만 보여 주는 점선. (CourseMap 과 같은 이유로 key·className 을 따로 줌) */}
      {stops.length >= 2 &&
        (roadPath ? (
          <Polyline key="road" className="course-line" positions={line} pathOptions={{ weight: 5, opacity: 0.85 }} />
        ) : (
          <Polyline key="straight" className="course-line" positions={line} pathOptions={{ weight: 4, dashArray: "8 8" }} />
        ))}

      {/* 아직 고르지 않은 곳: 작은 점, 찜한 곳은 하트 (하트가 점보다 위에) */}
      {places
        .filter((p) => !order.has(p.id))
        .map((p) => (
          <Marker
            key={p.id}
            position={[p.lat, p.lng]}
            icon={saved.has(p.id) ? heartIcon : dotIcons[mapCategoryOf(p)]}
            zIndexOffset={saved.has(p.id) ? 500 : 0}
          >
            {/* 브라우저 기본 title 말풍선은 늦게 떠서, 커서를 올리면 바로 뜨는 Leaflet 이름표를 씁니다. */}
            <Tooltip direction="top" offset={[0, -8]} className="pick-label">
              {saved.has(p.id) ? `♥ ${p.title}` : p.title}
            </Tooltip>
            <PlacePopup place={p} no={null} full={full} saved={saved.has(p.id)} onToggle={onToggle} />
          </Marker>
        ))}

      {/* 코스에 넣은 곳: 순서 번호 핀 (점보다 위에) */}
      {stops.map((s, i) => (
        <Marker
          key={`stop-${s.place.id}`}
          position={[s.place.lat, s.place.lng]}
          icon={pinIcon(i + 1, isMeal(s.place), active === s.place.id)}
          zIndexOffset={1000}
        >
          <Tooltip direction="top" offset={[0, -14]} className="pick-label">{`${i + 1}. ${s.place.title}`}</Tooltip>
          <PlacePopup place={s.place} no={i + 1} full={full} saved={saved.has(s.place.id)} onToggle={onToggle} />
        </Marker>
      ))}
    </MapContainer>
  );
}
