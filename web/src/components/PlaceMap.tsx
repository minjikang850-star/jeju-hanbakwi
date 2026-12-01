"use client";

// 장소 상세의 지도(Leaflet + OpenStreetMap). 이 장소는 큰 주황 핀, 가까운 곳은 작은 번호 핀.
// 브라우저에서만 동작하므로 PlaceMapView 를 통해 불러옵니다.
import "leaflet/dist/leaflet.css";
import L from "leaflet";
import { useEffect } from "react";
import { MapContainer, Marker, Popup, TileLayer, useMap } from "react-leaflet";
import type { CoastPlace } from "@/lib/coast";
import type { Nearby } from "@/lib/place";

const mainPin = L.divIcon({
  className: "",
  html: '<div class="course-pin is-meal" style="width:34px;height:34px">★</div>',
  iconSize: [34, 34],
  iconAnchor: [17, 17],
  popupAnchor: [0, -18],
});

const nearPin = (no: number) =>
  L.divIcon({ className: "", html: `<div class="course-pin" style="width:24px;height:24px;font-size:11px">${no}</div>`, iconSize: [24, 24], iconAnchor: [12, 12] });

// 이 장소와 가까운 곳이 모두 보이도록 범위를 맞춥니다.
function Fit({ points }: { points: [number, number][] }) {
  const map = useMap();
  const key = points.map((p) => p.join(",")).join(";");
  useEffect(() => {
    map.fitBounds(points, { padding: [36, 36], maxZoom: 13 });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [map, key]);
  return null;
}

export default function PlaceMap({ place, nearby }: { place: CoastPlace; nearby: Nearby[] }) {
  const points: [number, number][] = [[place.lat, place.lng], ...nearby.map((n) => [n.place.lat, n.place.lng] as [number, number])];
  return (
    <MapContainer center={[place.lat, place.lng]} zoom={12} scrollWheelZoom={false} className="z-0 h-full w-full">
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
        url="https://tile.openstreetmap.org/{z}/{x}/{y}.png"
      />
      <Fit points={points} />
      {nearby.map((n, i) => (
        <Marker key={n.place.id} position={[n.place.lat, n.place.lng]} icon={nearPin(i + 1)} title={n.place.title}>
          <Popup>
            {i + 1}. {n.place.title} · 직선 {n.km}km
          </Popup>
        </Marker>
      ))}
      <Marker position={[place.lat, place.lng]} icon={mainPin} title={place.title} zIndexOffset={1000}>
        <Popup>
          <strong>{place.title}</strong>
          <br />
          {place.address}
        </Popup>
      </Marker>
    </MapContainer>
  );
}
