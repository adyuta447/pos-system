import { useEffect, useState } from "react";

type State<T> = { key: string; data?: T; error?: string };

/**
 * Memuat data untuk `key`; fetch ulang saat key berganti atau reload dipanggil.
 * key null berarti tidak memuat apa pun (mis. peran tidak punya akses).
 */
export function useApi<T>(key: string | null, fetcher: () => Promise<T>) {
  const [nonce, setNonce] = useState(0);
  const [state, setState] = useState<State<T>>({ key: "" });
  const current = key === null ? null : `${key}#${nonce}`;

  useEffect(() => {
    if (current === null) return;
    let alive = true;
    fetcher().then(
      (data) => alive && setState({ key: current, data }),
      (err: Error) => alive && setState({ key: current, error: err.message }),
    );
    return () => {
      alive = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps -- key mewakili semua input fetcher
  }, [current]);

  const settled = state.key === current;
  return {
    data: settled ? state.data : undefined,
    loading: current !== null && !settled,
    error: settled ? (state.error ?? null) : null,
    reload: () => setNonce((n) => n + 1),
  };
}
