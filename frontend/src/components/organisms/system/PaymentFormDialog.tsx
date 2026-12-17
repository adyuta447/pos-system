"use client";

import { useState, type FormEvent } from "react";
import { TextInput } from "@/components/atoms/TextInput";
import { DialogActions } from "@/components/molecules/DialogActions";
import { FormField } from "@/components/molecules/FormField";
import { Modal } from "@/components/molecules/Modal";
import { Select } from "@/components/molecules/Select";
import type { BranchItem } from "@/data/mock";
import { submitPayment } from "@/lib/api/resources";

const MAX_PROOF_BYTES = 5 * 1024 * 1024;

interface PaymentFormDialogProps {
  branch: BranchItem;
  onClose: () => void;
}

export function PaymentFormDialog({ branch, onClose }: PaymentFormDialogProps) {
  const [method, setMethod] = useState<"transfer" | "qris">("transfer");
  const [proof, setProof] = useState<File | null>(null);
  const [notes, setNotes] = useState("");
  const [error, setError] = useState("");
  const [sending, setSending] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!proof) return setError("Pilih file bukti pembayaran.");
    if (proof.size > MAX_PROOF_BYTES) return setError("Ukuran file maksimal 5 MB.");
    setError("");
    setSending(true);
    try {
      await submitPayment(branch.id, { method, proof, notes: notes.trim() || undefined });
      onClose();
      window.alert("Bukti pembayaran terkirim. Menunggu konfirmasi admin.");
    } catch (err) {
      setError((err as Error).message);
      setSending(false);
    }
  }

  return (
    <Modal title={`Bayar Langganan — ${branch.name}`} onClose={onClose}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <FormField label="Metode">
          <Select
            ariaLabel="Metode"
            value={method}
            options={[
              { value: "transfer", label: "Transfer" },
              { value: "qris", label: "QRIS" },
            ]}
            onChange={(v) => setMethod(v as "transfer" | "qris")}
          />
        </FormField>
        <FormField label="Bukti Pembayaran (JPG, PNG, WEBP, PDF, maks 5 MB)" htmlFor="bayar-bukti">
          <input
            id="bayar-bukti"
            type="file"
            required
            accept="image/jpeg,image/png,image/webp,application/pdf"
            onChange={(e) => setProof(e.target.files?.[0] ?? null)}
            className="block w-full text-[13px] text-ink-2"
          />
        </FormField>
        <FormField label="Catatan" htmlFor="bayar-catatan">
          <TextInput id="bayar-catatan" value={notes} onChange={(e) => setNotes(e.target.value)} placeholder="Opsional" />
        </FormField>
        {error && (
          <p role="alert" className="text-[12px] text-warning-ink">
            {error}
          </p>
        )}
        <DialogActions onCancel={onClose} submitLabel={sending ? "Mengirim…" : "Kirim"} disabled={sending} className="pt-2" />
      </form>
    </Modal>
  );
}
