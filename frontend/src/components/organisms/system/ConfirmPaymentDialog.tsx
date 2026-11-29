"use client";

import { useEffect, useState, type FormEvent } from "react";
import { Button } from "@/components/atoms/Button";
import { TextInput } from "@/components/atoms/TextInput";
import { DialogActions } from "@/components/molecules/DialogActions";
import { FormField } from "@/components/molecules/FormField";
import { Modal } from "@/components/molecules/Modal";
import type { Payment } from "@/lib/api/mappers";
import { confirmPayment, getDefaultExpiry } from "@/lib/api/resources";

interface ConfirmPaymentDialogProps {
  payment: Payment;
  onClose: () => void;
  /** Dipanggil saat dialog ditutup setelah key terbit, agar daftar dimuat ulang. */
  onDone: () => void;
}

export function ConfirmPaymentDialog({ payment, onClose, onDone }: ConfirmPaymentDialogProps) {
  const [expiresAt, setExpiresAt] = useState("");
  const [notes, setNotes] = useState("");
  const [error, setError] = useState("");
  const [sending, setSending] = useState(false);
  const [key, setKey] = useState("");
  const [copied, setCopied] = useState("");

  useEffect(() => {
    let alive = true;
    getDefaultExpiry(payment.id).then(
      (d) => alive && setExpiresAt((cur) => cur || d),
      (err: Error) => alive && setError(err.message),
    );
    return () => {
      alive = false;
    };
  }, [payment.id]);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError("");
    setSending(true);
    try {
      setKey((await confirmPayment(payment.id, expiresAt, notes.trim() || undefined)).license_key);
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setSending(false);
    }
  }

  function copyKey() {
    navigator.clipboard.writeText(key).then(
      () => setCopied("Tersalin"),
      () => setCopied("Gagal menyalin"),
    );
  }

  const title = `Konfirmasi — ${payment.umkmName} / ${payment.branchName}`;
  if (key)
    return (
      <Modal title={title} onClose={onDone}>
        <div className="space-y-3 text-[13px]">
          <p className="text-ink">Pembayaran dikonfirmasi. License key:</p>
          <div className="flex items-center gap-2">
            <span className="min-w-0 flex-1 truncate font-mono text-[12px] text-ink-2">{key}</span>
            <Button size="sm" variant="outline" onClick={copyKey}>
              Salin
            </Button>
          </div>
          <p role="status" className="text-[12px] text-ink-2">
            {copied}
          </p>
          <div className="flex justify-end">
            <Button size="sm" variant="dark" onClick={onDone}>
              Selesai
            </Button>
          </div>
        </div>
      </Modal>
    );

  return (
    <Modal title={title} onClose={onClose}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <FormField label="Tablet terkunci mulai tanggal" htmlFor="konfirmasi-exp">
          <TextInput id="konfirmasi-exp" type="date" required value={expiresAt} onChange={(e) => setExpiresAt(e.target.value)} />
        </FormField>
        <FormField label="Catatan" htmlFor="konfirmasi-catatan">
          <TextInput id="konfirmasi-catatan" value={notes} onChange={(e) => setNotes(e.target.value)} placeholder="Opsional" />
        </FormField>
        {error && (
          <p role="alert" className="text-[12px] text-warning-ink">
            {error}
          </p>
        )}
        <DialogActions onCancel={onClose} submitLabel={sending ? "Mengirim…" : "Konfirmasi"} disabled={sending} className="pt-2" />
      </form>
    </Modal>
  );
}
