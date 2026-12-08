"use client";

// 관리자 화면의 장소 입력 칸 (새 장소 · 고치기 같이 씀). 검사는 lib/admin.ts 의 formToBody 가 합니다.
import { X } from "lucide-react";
import { btnOutline, btnPrimary, card, inputClass } from "@/components/ui";
import { COAST_AREAS, COAST_KINDS } from "@/lib/coast";
import type { PlaceForm } from "@/lib/admin";
import { ADMIN_TEXT as T } from "@/lib/brand";

type Props = {
  heading: string;
  form: PlaceForm;
  errors: Partial<Record<keyof PlaceForm, string>>;
  saving: boolean;
  onChange: (form: PlaceForm) => void;
  onSave: () => void;
  onClose: () => void;
};

const TEXT_FIELDS = ["address", "one_liner", "tags", "image_url", "image_credit", "image_source_url"] as const;

export function AdminPlaceForm({ heading, form, errors, saving, onChange, onSave, onClose }: Props) {
  const set = (key: keyof PlaceForm, value: string) => onChange({ ...form, [key]: value });

  function field(key: keyof PlaceForm, input: React.ReactNode) {
    return (
      <label key={key} className="block space-y-1 text-sm font-semibold">
        <span>{T.fields[key]}</span>
        {input}
        {errors[key] && (
          <span role="alert" className="block text-xs font-semibold text-secondary">
            {errors[key]}
          </span>
        )}
      </label>
    );
  }

  const text = (key: keyof PlaceForm, placeholder?: string) => (
    <input
      value={form[key]}
      onChange={(e) => set(key, e.target.value)}
      placeholder={placeholder}
      aria-label={T.fields[key]}
      aria-invalid={Boolean(errors[key])}
      className={inputClass}
    />
  );

  return (
    <form
      className={`${card} space-y-4 p-5`}
      onSubmit={(e) => {
        e.preventDefault();
        onSave();
      }}
    >
      <div className="flex items-center justify-between gap-2">
        <h2 className="text-lg font-extrabold">{heading}</h2>
        <button type="button" onClick={onClose} aria-label={T.cancel} className="flex size-8 items-center justify-center rounded-pill hover:bg-sand">
          <X size={18} aria-hidden="true" />
        </button>
      </div>
      <div className="grid gap-3 sm:grid-cols-2">
        {field("title", text("title"))}
        <div className="grid grid-cols-2 gap-3">
          {field(
            "kind",
            <select aria-label={T.fields.kind} value={form.kind} onChange={(e) => set("kind", e.target.value)} className={inputClass}>
              {COAST_KINDS.map((k) => (
                <option key={k}>{k}</option>
              ))}
            </select>,
          )}
          {field(
            "area",
            <select aria-label={T.fields.area} value={form.area} onChange={(e) => set("area", e.target.value)} className={inputClass}>
              {COAST_AREAS.map((a) => (
                <option key={a}>{a}</option>
              ))}
            </select>,
          )}
        </div>
        {field("lat", text("lat", T.placeholders.lat))}
        {field("lng", text("lng", T.placeholders.lng))}
        {TEXT_FIELDS.map((key) => field(key, text(key, key === "tags" ? T.placeholders.tags : undefined)))}
      </div>
      <div className="flex flex-wrap gap-2">
        <button type="submit" disabled={saving} className={btnPrimary}>
          {saving ? T.saving : T.save}
        </button>
        <button type="button" onClick={onClose} className={btnOutline}>
          {T.cancel}
        </button>
      </div>
    </form>
  );
}
