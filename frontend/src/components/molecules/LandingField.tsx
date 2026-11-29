import type { InputHTMLAttributes } from "react";

interface LandingFieldProps extends Omit<InputHTMLAttributes<HTMLInputElement>, "onChange"> {
  id: string;
  label: string;
  onValueChange: (value: string) => void;
}

/** Label + input bergaya landing. Teks 16px supaya Safari iOS tidak zoom saat input difokus. */
export function LandingField({ id, label, onValueChange, ...input }: LandingFieldProps) {
  return (
    <div className="flex flex-col gap-2">
      <label htmlFor={id} className="text-[14px] font-medium text-lp-text">
        {label}
      </label>
      <input
        id={id}
        {...input}
        onChange={(e) => onValueChange(e.target.value)}
        className="h-12 w-full rounded-2xl border border-lp-border bg-white px-4 text-[16px] text-lp-text outline-none transition placeholder:text-lp-supporting/60 hover:border-line-strong focus:border-lp-text focus:ring-4 focus:ring-lp-text/10"
      />
    </div>
  );
}
