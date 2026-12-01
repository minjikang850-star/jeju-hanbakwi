"use client";

// 장소 상세: 카드를 누르면 오는 화면. 사진 → 기본 정보 → 여행할 때 알아 둘 것(일출·일몰, 공식 안내, 길찾기) → 지도·가까운 곳
import Image from "next/image";
import Link from "next/link";
import { useParams } from "next/navigation";
import { ArrowLeft, ExternalLink, MapPin, Navigation, Route, Sunrise, Sunset } from "lucide-react";
import { PlaceGuideNotes } from "@/components/PlaceGuideNotes";
import { PlaceMapView } from "@/components/PlaceMapView";
import { PlaceSunInfo } from "@/components/PlaceSunInfo";
import { Empty, ErrorBox, Loading } from "@/components/States";
import { usePlaceDetail } from "@/hooks/usePlaceDetail";
import { kakaoDirectionsUrl, kakaoMapUrl } from "@/lib/place";
import { COAST_TEXT, PLACE_TEXT } from "@/lib/brand";

export default function PlaceDetailPage() {
  const { id } = useParams<{ id: string }>();
  const d = usePlaceDetail(Number(id));

  const back = (
    <Link href="/" className="inline-flex items-center gap-1 text-sm font-semibold text-secondary hover:underline">
      <ArrowLeft size={16} aria-hidden="true" />
      {PLACE_TEXT.back}
    </Link>
  );

  if (d.status === "loading") return <Loading text={COAST_TEXT.loading} />;
  if (d.status === "error") return <ErrorBox title={COAST_TEXT.error} hint={COAST_TEXT.errorHint} onRetry={d.retry} />;
  if (!d.place)
    return (
      <div className="space-y-4">
        {back}
        <Empty title={PLACE_TEXT.notFound} />
      </div>
    );

  const p = d.place;
  const image = p.image;

  return (
    <article className="space-y-8">
      {back}

      {/* 사진과 이름 */}
      <header className="relative -mx-4 overflow-hidden bg-linear-to-br from-secondary to-ink text-white md:mx-0 md:rounded-card">
        <div className="relative aspect-[16/9] max-h-[420px] w-full md:aspect-[21/9]">
          {image && <Image src={image.src} alt={p.title} fill priority sizes="(min-width: 1152px) 1152px, 100vw" className="object-cover" />}
          <div className="absolute inset-0 bg-linear-to-t from-ink/85 via-ink/20 to-transparent" aria-hidden="true" />
          <div className="absolute inset-x-0 bottom-0 space-y-2 p-5 md:p-8">
            <p className="flex flex-wrap gap-1.5 text-xs font-bold">
              <span className="rounded-md bg-primary px-2 py-0.5">{p.kind}</span>
              <span className="rounded-md bg-white/20 px-2 py-0.5">{p.area}</span>
              {d.spots.map((s) => (
                <span key={s} className="inline-flex items-center gap-1 rounded-md bg-white px-2 py-0.5 text-primary-dark">
                  {s === "일출" ? <Sunrise size={13} aria-hidden="true" /> : <Sunset size={13} aria-hidden="true" />}
                  {PLACE_TEXT.sunHeading[s]}
                </span>
              ))}
            </p>
            <h1 className="text-3xl font-extrabold md:text-4xl">{p.title}</h1>
            <p className="max-w-2xl text-white/90">{p.one_liner}</p>
          </div>
          {image && (
            <a href={image.page} target="_blank" rel="noopener noreferrer" className="absolute right-2 top-2 rounded bg-ink/50 px-1.5 text-[11px] text-white/90 hover:underline">
              사진: {image.author} · {image.license}
            </a>
          )}
        </div>
      </header>

      <div className="grid gap-8 lg:grid-cols-[1fr_24rem]">
        <div className="space-y-8">
          {/* 기본 정보 */}
          <section aria-labelledby="basic" className="space-y-3">
            <h2 id="basic" className="text-xl font-extrabold">
              {PLACE_TEXT.basicHeading}
            </h2>
            <dl className="divide-y divide-line rounded-card border border-line bg-surface text-sm">
              <Row label="종류" value={p.kind} />
              <Row label="권역" value={p.area} />
              <Row label="주소" value={p.address} />
              <Row label="위치" value={`북위 ${p.lat.toFixed(4)} · 동경 ${p.lng.toFixed(4)}`} />
              <Row
                label="해시태그"
                value={
                  <span className="flex flex-wrap gap-1.5">
                    {p.tags.map((t) => (
                      <span key={t} className="rounded-md border border-line bg-sand px-1.5 py-0.5 text-xs text-muted">
                        #{t}
                      </span>
                    ))}
                  </span>
                }
              />
            </dl>
          </section>

          {/* 여행할 때 필요한 정보 */}
          <section aria-labelledby="travel" className="space-y-3">
            <h2 id="travel" className="text-xl font-extrabold">
              {PLACE_TEXT.travelHeading}
            </h2>
            <PlaceSunInfo spots={d.spots} times={d.sun.times} status={d.sun.status} />
            <PlaceGuideNotes place={p} />
            <div className="flex flex-wrap gap-2">
              <ActionLink href={kakaoDirectionsUrl(p)} icon={<Navigation size={15} aria-hidden="true" />} label={PLACE_TEXT.directions} external primary />
              <ActionLink href={kakaoMapUrl(p)} icon={<MapPin size={15} aria-hidden="true" />} label={PLACE_TEXT.openMap} external />
              <ActionLink href="/coast/course" icon={<Route size={15} aria-hidden="true" />} label={PLACE_TEXT.course} />
            </div>
          </section>
        </div>

        <aside className="space-y-8">
          <section aria-labelledby="map" className="space-y-3">
            <h2 id="map" className="text-xl font-extrabold">
              {PLACE_TEXT.mapHeading}
            </h2>
            <div className="h-72 overflow-hidden rounded-card border border-line">
              <PlaceMapView place={p} nearby={d.nearby} />
            </div>
          </section>

          <section aria-labelledby="nearby" className="space-y-3">
            <h2 id="nearby" className="text-xl font-extrabold">
              {PLACE_TEXT.nearbyHeading}
            </h2>
            <ol className="divide-y divide-line rounded-card border border-line bg-surface">
              {d.nearby.map((n, i) => (
                <li key={n.place.id}>
                  <Link href={`/coast/${n.place.id}`} className="flex items-center gap-3 px-4 py-3 hover:bg-sand">
                    <span className="flex size-6 shrink-0 items-center justify-center rounded-full bg-secondary text-xs font-bold text-white">{i + 1}</span>
                    <span className="min-w-0 flex-1">
                      <span className="block truncate font-semibold">{n.place.title}</span>
                      <span className="text-xs text-muted">{n.place.kind}</span>
                    </span>
                    <span className="shrink-0 text-xs text-muted">
                      {PLACE_TEXT.nearbyNote} {n.km}km
                    </span>
                  </Link>
                </li>
              ))}
            </ol>
          </section>
        </aside>
      </div>

      <p className="text-xs text-muted">{COAST_TEXT.notice}</p>
    </article>
  );
}

function Row({ label, value }: { label: string; value: React.ReactNode }) {
  return (
    <div className="grid grid-cols-[5rem_1fr] gap-3 px-4 py-3">
      <dt className="font-semibold text-muted">{label}</dt>
      <dd>{value}</dd>
    </div>
  );
}

function ActionLink({ href, icon, label, external = false, primary = false }: { href: string; icon: React.ReactNode; label: string; external?: boolean; primary?: boolean }) {
  const cls = `inline-flex items-center gap-1.5 rounded-pill px-4 py-2 text-sm font-semibold ${
    primary ? "bg-primary text-white hover:bg-primary-dark" : "border border-line bg-surface text-ink hover:bg-sand"
  }`;
  return external ? (
    <a href={href} target="_blank" rel="noopener noreferrer" className={cls}>
      {icon}
      {label}
      <ExternalLink size={12} aria-hidden="true" />
    </a>
  ) : (
    <Link href={href} className={cls}>
      {icon}
      {label}
    </Link>
  );
}
