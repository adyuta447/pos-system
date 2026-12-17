"use client";

import { useEffect, useState } from "react";
import { Modal } from "@/components/molecules/Modal";
import { getPaymentProof } from "@/lib/api/resources";

/** Bukti dimuat sebagai blob (butuh header auth); object URL dicabut saat dialog ditutup. */
export function PaymentProofDialog({ paymentId, onClose }: { paymentId: string; onClose: () => void }) {
  const [proof, setProof] = useState<{ url: string; pdf: boolean } | null>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    let url = "";
    let alive = true;
    getPaymentProof(paymentId).then(
      (blob) => {
        if (!alive) return;
        url = URL.createObjectURL(blob);
        const pdf = blob.type === "application/pdf";
        if (pdf) window.open(url, "_blank", "noopener");
        setProof({ url, pdf });
      },
      (err: Error) => alive && setError(err.message),
    );
    return () => {
      alive = false;
      if (url) URL.revokeObjectURL(url);
    };
  }, [paymentId]);

  return (
    <Modal title="Bukti Pembayaran" onClose={onClose}>
      {error ? (
        <p role="alert" className="text-[12px] text-warning-ink">
          {error}
        </p>
      ) : !proof ? (
        <p className="text-[13px] text-ink-3">Memuat…</p>
      ) : proof.pdf ? (
        <p className="text-[13px] text-ink-2">
          PDF dibuka di tab baru.{" "}
          <a href={proof.url} target="_blank" rel="noopener" className="underline">
            Buka lagi
          </a>
        </p>
      ) : (
        // eslint-disable-next-line @next/next/no-img-element -- object URL lokal, next/image tidak berlaku
        <img src={proof.url} alt="Bukti pembayaran" className="max-h-[70vh] w-full rounded-sm2 object-contain" />
      )}
    </Modal>
  );
}
