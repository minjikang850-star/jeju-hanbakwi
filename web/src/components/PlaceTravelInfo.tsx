// 장소 상세의 "기본 정보" 표. 종류·권역·주소는 우리 데이터, 그 아래 운영시간·주차·화장실·샤워장·반려동물·유모차·휠체어 …는
// 한국관광공사 공식 값(서버 GET /coast/{id}/info)을 그대로 보여 줍니다. 공식 자료에 없는 칸은 줄째 빼고, 지어내지 않습니다.
import { Accessibility, Baby, CalendarX, Car, Clock, Dog, Phone, ShowerHead, Ticket, Toilet, Users, type LucideIcon } from "lucide-react";
import type { CoastPlace } from "@/lib/coast";
import { TRAVEL_FIELD_KEYS, type TravelFieldKey, type TravelInfo } from "@/lib/place";
import { PLACE_TEXT } from "@/lib/brand";

const ICONS: Record<TravelFieldKey, LucideIcon> = {
  hours: Clock,
  closed: CalendarX,
  fee: Ticket,
  parking: Car,
  restroom: Toilet,
  shower: ShowerHead,
  pet: Dog,
  stroller: Baby,
  wheelchair: Accessibility,
  family: Users,
  contact: Phone,
};

type Props = { place: CoastPlace; info: TravelInfo | null; status: "idle" | "loading" | "ready" | "error" };

export function PlaceTravelInfo({ place, info, status }: Props) {
  const official = status === "ready" && info?.status === "official";

  return (
    <div className="space-y-2">
      <dl className="divide-y divide-line rounded-card border border-line bg-surface text-sm">
        <Row label="종류" value={place.kind} />
        <Row label="권역" value={place.area} />
        <Row label="주소" value={place.address} />
        <Row
          label="해시태그"
          value={
            <span className="flex flex-wrap gap-1.5">
              {place.tags.map((t) => (
                <span key={t} className="rounded-md border border-line bg-sand px-1.5 py-0.5 text-xs text-muted">
                  #{t}
                </span>
              ))}
            </span>
          }
        />
        {official &&
          TRAVEL_FIELD_KEYS.map((key) => {
            const value = info.fields[key] ?? null; // 예전 서버에는 shower 칸이 없음
            if (!value) return null; // 공식 정보가 없는 칸은 보여 주지 않음
            const Icon = ICONS[key];
            return (
              <Row
                key={key}
                label={
                  <span className="inline-flex items-center gap-1.5">
                    <Icon size={15} className="text-primary" aria-hidden="true" />
                    {PLACE_TEXT.infoLabels[key]}
                  </span>
                }
                value={value}
              />
            );
          })}
      </dl>
      <p className="text-xs text-muted" aria-live="polite">
        {status === "loading" && PLACE_TEXT.infoLoading}
        {status === "error" && PLACE_TEXT.infoError}
        {status === "ready" && info?.status === "shops" && PLACE_TEXT.infoShops}
        {status === "ready" && info?.status === "none" && PLACE_TEXT.infoNone}
        {official && `${PLACE_TEXT.infoSource}${info.source}${info.updated ? ` · ${info.updated} 수정` : ""}`}
      </p>
    </div>
  );
}

function Row({ label, value }: { label: React.ReactNode; value: React.ReactNode }) {
  return (
    <div className="grid grid-cols-[6.5rem_1fr] gap-3 px-4 py-3">
      <dt className="font-semibold text-muted">{label}</dt>
      <dd className="break-words">{value}</dd>
    </div>
  );
}
