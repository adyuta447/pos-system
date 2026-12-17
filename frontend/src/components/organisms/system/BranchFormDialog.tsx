"use client";

import { useState, type FormEvent } from "react";
import { TextInput } from "@/components/atoms/TextInput";
import { DialogActions } from "@/components/molecules/DialogActions";
import { FormField } from "@/components/molecules/FormField";
import { Modal } from "@/components/molecules/Modal";
import { Select } from "@/components/molecules/Select";

export interface BranchFormValues {
  umkmId: string;
  name: string;
  address: string;
  phone: string;
}

interface BranchFormDialogProps {
  umkms: { id: string; name: string }[];
  onSave: (values: BranchFormValues) => void;
  onClose: () => void;
}

export function BranchFormDialog({ umkms, onSave, onClose }: BranchFormDialogProps) {
  const [values, setValues] = useState<BranchFormValues>({ umkmId: umkms[0]?.id ?? "", name: "", address: "", phone: "" });
  const set = (key: keyof BranchFormValues) => (e: { target: { value: string } }) =>
    setValues((v) => ({ ...v, [key]: e.target.value }));

  function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!values.umkmId || !values.name.trim()) return;
    onSave({ ...values, name: values.name.trim(), address: values.address.trim(), phone: values.phone.trim() });
  }

  return (
    <Modal title="Tambah Cabang" onClose={onClose}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <FormField label="UMKM">
          <Select
            ariaLabel="UMKM"
            value={values.umkmId}
            options={umkms.map((u) => ({ value: u.id, label: u.name }))}
            onChange={(v) => setValues((s) => ({ ...s, umkmId: v }))}
          />
        </FormField>
        <FormField label="Nama Cabang" htmlFor="cabang-nama">
          <TextInput id="cabang-nama" value={values.name} onChange={set("name")} required placeholder="Contoh: Cabang Sudirman" />
        </FormField>
        <FormField label="Alamat" htmlFor="cabang-alamat">
          <TextInput id="cabang-alamat" value={values.address} onChange={set("address")} placeholder="Jl. Sudirman No. 5" />
        </FormField>
        <FormField label="Telepon" htmlFor="cabang-telepon">
          <TextInput id="cabang-telepon" type="tel" value={values.phone} onChange={set("phone")} placeholder="08129998887" />
        </FormField>
        <DialogActions onCancel={onClose} submitLabel="Simpan Cabang" className="pt-2" />
      </form>
    </Modal>
  );
}
