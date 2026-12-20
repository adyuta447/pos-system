import type { ReactNode } from "react";

interface LoadStateProps {
  loading: boolean;
  error: string | null;
  onRetry: () => void;
  empty?: boolean;
  children: ReactNode;
}

/** "Memuat…", pesan galat dengan tombol coba lagi, atau "Belum ada data" sebelum isi panel. */
export function LoadState({ loading, error, onRetry, empty, children }: LoadStateProps) {
  if (error) {
    return (
      <div role="alert" className="flex flex-col items-center gap-3 px-4 py-10 text-center text-[13px] text-ink-2">
        <p>{error}</p>
        <button
          type="button"
          onClick={onRetry}
          className="cursor-pointer rounded-ctrl border border-line px-3 py-1.5 text-ink hover:bg-hover"
        >
          Coba lagi
        </button>
      </div>
    );
  }
  if (loading) return <p className="px-4 py-10 text-center text-[13px] text-ink-3">Memuat…</p>;
  if (empty) return <p className="px-4 py-10 text-center text-[13px] text-ink-3">Belum ada data</p>;
  return <>{children}</>;
}
