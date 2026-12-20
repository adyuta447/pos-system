"use client";

import { LogOut } from "lucide-react";
import { useRouter } from "next/navigation";
import { Avatar } from "@/components/atoms/Avatar";
import { initialsOf } from "@/config/nav";
import { logout, useSessionUser } from "@/lib/session";

export function UserCard() {
  const user = useSessionUser();
  const router = useRouter();

  return (
    <div className="rounded-ctrl border border-line bg-card p-2 shadow-card">
      <div className="flex items-center gap-2.5">
        <Avatar alt={user.name} initials={initialsOf(user.name)} online />
        <div className="min-w-0 flex-1 leading-tight">
          <span className="block truncate text-[13px] font-semibold text-ink">{user.name}</span>
          <span className="block truncate text-[11px] text-ink-3">{user.email}</span>
        </div>
        <button
          type="button"
          onClick={() => logout(router.replace)}
          aria-label="Logout"
          title="Logout"
          className="grid size-7 shrink-0 cursor-pointer place-items-center rounded-sm2 text-ink-3 hover:bg-hover hover:text-ink"
        >
          <LogOut className="size-3.5" strokeWidth={1.75} aria-hidden />
        </button>
      </div>
    </div>
  );
}
