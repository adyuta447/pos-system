import type { DemoAccount } from "@/config/accounts";
import { ROLE_META } from "@/config/nav";

interface DemoAccountListProps {
  accounts: DemoAccount[];
  password: string;
  onPick: (account: DemoAccount) => void;
}

export function DemoAccountList({ accounts, password, onPick }: DemoAccountListProps) {
  return (
    <div className="rounded-2xl bg-lp-grey p-4">
      <p className="text-[14px] font-semibold text-lp-text">Akun demo</p>
      <ul className="mt-2 flex flex-col">
        {accounts.map((account) => (
          <li key={account.email}>
            <button
              type="button"
              onClick={() => onPick(account)}
              className="flex min-h-11 w-full cursor-pointer flex-col items-start justify-center gap-0.5 rounded-xl px-3 py-2 text-left transition-colors hover:bg-white sm:flex-row sm:items-center sm:justify-between sm:gap-3"
            >
              <span className="break-all font-mono text-[13px] font-medium text-lp-text">{account.email}</span>
              <span className="shrink-0 text-[13px] text-lp-supporting">{ROLE_META[account.role].title}</span>
            </button>
          </li>
        ))}
      </ul>
      <p className="mt-2 px-3 text-[13px] text-lp-supporting">
        Kata sandi semua akun demo: <span className="font-mono font-semibold text-lp-text">{password}</span>
      </p>
    </div>
  );
}
