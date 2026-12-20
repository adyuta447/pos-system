import { LogOut } from "lucide-react";
import { useRouter } from "next/navigation";
import { PopoverCard } from "@/components/molecules/PopoverCard";
import { ROLE_TITLES } from "@/config/nav";
import { logout, useSessionUser } from "@/lib/session";

export function AccountPopover() {
  const user = useSessionUser();
  const router = useRouter();
  return (
    <PopoverCard width="w-[230px]">
      <div className="border-b border-line-subtle px-2 pb-2">
        <p className="truncate text-[13px] font-semibold text-ink">{user.name}</p>
        <p className="truncate text-[11.5px] text-ink-3">{user.email}</p>
        <p className="mt-0.5 text-[11px] text-ink-3">{ROLE_TITLES[user.role]}</p>
      </div>
      <div className="mt-1.5">
        <button
          type="button"
          onClick={() => logout(router.replace)}
          className="flex w-full cursor-pointer items-center gap-2 rounded-sm2 px-2 py-1.5 text-left text-[12.5px] text-ink-2 hover:bg-hover hover:text-ink"
        >
          <LogOut className="size-3.5" strokeWidth={1.75} aria-hidden />
          Logout
        </button>
      </div>
    </PopoverCard>
  );
}
