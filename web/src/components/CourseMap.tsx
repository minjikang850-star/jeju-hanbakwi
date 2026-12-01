"use client";

// 코스 지도(Leaflet + OpenStreetMap). 브라우저에서만 동작하므로 CourseMapView 를 통해 불러옵니다.
// 번호 핀(일정 번호와 같음) → 점선으로 차례대로 잇고 → 선 가운데에 "약 N분" 을 붙입니다.
import "leaflet/dist/leaflet.css";
import L from "leaflet";
import { useEffect, useState } from "react";
import { MapContainer, Marker, Polyline, Popup, TileLayer, useMap, useMapEvents } from "react-leaflet";
import type { CourseLeg, CourseStop } from "@/lib/course";

type Props = {
  stops: CourseStop[];
  legs: CourseLeg[];
  roadPath: [number, number][] | null; // 실제 도로 선. 없으면 장소끼리 점선으로 잇습니다.
  active: number | null; // 고른 장소의 순서(0부터). 없으면 null
  onSelect: (index: number) => void;
};

const isMeal = (label: string) => label === "점심" || label === "저녁";

// Leaflet 기본 핀 이미지는 번들러에서 경로가 깨지기 쉬워서, CSS 로 그린 번호 핀(divIcon)을 씁니다. (globals.css 의 .course-pin)
function pinIcon(no: number, meal: boolean, active: boolean) {
  return L.divIcon({
    className: "", // Leaflet 기본 클래스(흰 네모)를 없앱니다
    html: `<div class="course-pin${meal ? " is-meal" : ""}${active ? " is-active" : ""}">${no}</div>`,
    iconSize: [30, 30],
    iconAnchor: [15, 15], // 동그라미 가운데가 좌표
    popupAnchor: [0, -16],
  });
}

function legIcon(minutes: number) {
  return L.divIcon({ className: "", html: `<span class="course-leg">약 ${minutes}분</span>`, iconSize: [0, 0] });
}

// 코스가 바뀌면 모든 장소가 보이도록 범위를 맞춥니다. (장소 번호들을 이은 글자가 바뀔 때만)
function FitCourse({ stops }: { stops: CourseStop[] }) {
  const map = useMap();
  const key = stops.map((s) => s.place.id).join(",");
  useEffect(() => {
    if (stops.length === 0) return;
    map.fitBounds(
      stops.map((s) => [s.place.lat, s.place.lng] as [number, number]),
      { padding: [40, 40], maxZoom: 13 },
    );
    // stops 는 key 가 같으면 같은 코스라서 key 로만 다시 맞춥니다.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [map, key]);
  return null;
}

// 일정에서 장소를 고르면 지도를 그곳으로 옮깁니다.
function FlyToActive({ stops, active }: { stops: CourseStop[]; active: number | null }) {
  const map = useMap();
  useEffect(() => {
    const target = active === null ? null : stops[active];
    if (target) map.flyTo([target.place.lat, target.place.lng], Math.max(map.getZoom(), 12), { duration: 0.6 });
  }, [map, stops, active]);
  return null;
}

// 두 핀이 화면에서 이만큼(px) 떨어져 있어야 구간 시간 글자를 붙입니다. 가까우면 글자가 핀을 가려서 뺍니다.
// (확대하면 멀어지므로 다시 보입니다. 시간은 아래 일정에도 늘 적혀 있습니다)
const LABEL_MIN_PX = 90;

function LegLabels({ legs }: { legs: CourseLeg[] }) {
  const map = useMap();
  const [zoom, setZoom] = useState(() => map.getZoom());
  useMapEvents({ zoomend: () => setZoom(map.getZoom()) });

  return legs
    .filter((leg) => map.project([leg.from.lat, leg.from.lng], zoom).distanceTo(map.project([leg.to.lat, leg.to.lng], zoom)) >= LABEL_MIN_PX)
    .map((leg) => (
      <Marker
        key={`${leg.fromNo}-${leg.toNo}`}
        position={[(leg.from.lat + leg.to.lat) / 2, (leg.from.lng + leg.to.lng) / 2]}
        icon={legIcon(leg.minutes)}
        interactive={false}
        keyboard={false}
      />
    ));
}

export default function CourseMap({ stops, legs, roadPath, active, onSelect }: Props) {
  return (
    <MapContainer center={[33.38, 126.55]} zoom={10} scrollWheelZoom={false} className="z-0 h-full w-full">
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
        url="https://tile.openstreetmap.org/{z}/{x}/{y}.png"
      />
      <FitCourse stops={stops} />
      <FlyToActive stops={stops} active={active} />

      {/* 이동 선: 도로 정보가 있으면 실제 도로를 따라 실선, 없으면 순서만 보여 주는 점선.
          key 를 달리 주어 둘이 바뀔 때 새로 그립니다. (같은 선을 고쳐 쓰면 점선 설정이 남음)
          className 은 pathOptions 가 아니라 따로 줍니다. pathOptions 안의 className 은 운영 빌드에서 빠져 색이 기본 파랑이 됨 */}
      {roadPath ? (
        <Polyline key="road" className="course-line" positions={roadPath} pathOptions={{ weight: 5, opacity: 0.85 }} />
      ) : (
        <Polyline
          key="straight"
          className="course-line"
          positions={stops.map((s) => [s.place.lat, s.place.lng] as [number, number])}
          pathOptions={{ weight: 4, dashArray: "8 8" }}
        />
      )}

      {/* 구간 시간: 두 장소의 가운데에 */}
      <LegLabels legs={legs} />

      {stops.map((s, i) => (
        <Marker
          key={s.place.id}
          position={[s.place.lat, s.place.lng]}
          icon={pinIcon(i + 1, isMeal(s.label), active === i)}
          title={`${i + 1}. ${s.place.title}`}
          zIndexOffset={active === i ? 1000 : 0}
          eventHandlers={{ click: () => onSelect(i) }}
        >
          <Popup>
            <strong>
              {i + 1}. {s.place.title}
            </strong>
            <br />
            {s.time} · {s.label} · {s.minutes}분 머무르기
          </Popup>
        </Marker>
      ))}
    </MapContainer>
  );
}
