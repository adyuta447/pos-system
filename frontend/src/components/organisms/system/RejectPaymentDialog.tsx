"use client";

import { useState, type FormEvent } from "react";
import { TextInput } from "@/components/atoms/TextInput";
import { DialogActions } from "@/components/molecules/DialogActions";
import { FormField } from "@/components/molecules/FormField";
import { Modal } from "@/components/molecules/Modal";
import type { Payment } from "@/lib/api/mappers";
import { rejectPayment } from "@/lib/api/resources";

interface RejectPaymentDialogProps {
  payment: Payment;
  onClose: () => void;
  onDone: () => void;
}

export function RejectPaymentDialog({ payment, onClose, onDone }: RejectPaymentDialogProps) {
  const [notes, setNotes] = useState("");
  const [error, setError] = useState("");
  const [sending, setSending] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!notes.trim()) return setError("Alasan wajib diisi.");
    setError("");
    setSending(true);
    try {
      await rejectPayment(payment.id, notes.trim());
      onDone();
    } catch (err) {
      setError((err as Error).message);
      setSending(false);
    }
  }

  return (
    <Modal title={`Tolak — ${payment.umkmName} / ${payment.branchName}`} onClose={onClose}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <FormField label="Alasan" htmlFor="tolak-alasan">
          <TextInput id="tolak-alasan" required value={notes} onChange={(e) => setNotes(e.target.value)} />
        </FormField>
        {error && (
          <p role="alert" className="text-[12px] text-warning-ink">
            {error}
          </p>
        )}
        <DialogActions onCancel={onClose} submitLabel={sending ? "Mengirim…" : "Tolak"} disabled={sending} className="pt-2" />
      </form>
    </Modal>
  );
}
