import { PopoverCard } from "@/components/molecules/PopoverCard";

export function InboxPopover() {
  return (
    <PopoverCard title="PESAN MASUK" width="w-[300px]">
      {/* Pesan masuk belum punya endpoint. */}
      <p className="px-2 py-4 text-center text-[12.5px] text-ink-3">Belum ada data</p>
    </PopoverCard>
  );
}
