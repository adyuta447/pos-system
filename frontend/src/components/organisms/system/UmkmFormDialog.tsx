"use client";

import { useState, type FormEvent } from "react";
import { TextInput } from "@/components/atoms/TextInput";
import { DialogActions } from "@/components/molecules/DialogActions";
import { FormField } from "@/components/molecules/FormField";
import { Modal } from "@/components/molecules/Modal";

export interface UmkmFormValues {
  name: string;
  phone: string;
  address: string;
}

interface UmkmFormDialogProps {
  onSave: (values: UmkmFormValues) => void;
  onClose: () => void;
}

export function UmkmFormDialog({ onSave, onClose }: UmkmFormDialogProps) {
  const [values, setValues] = useState<UmkmFormValues>({ name: "", phone: "", address: "" });
  const set = (key: keyof UmkmFormValues) => (e: { target: { value: string } }) =>
    setValues((v) => ({ ...v, [key]: e.target.value }));

  function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!values.name.trim()) return;
    onSave({ name: values.name.trim(), phone: values.phone.trim(), address: values.address.trim() });
  }

  return (
    <Modal title="Tambah UMKM" onClose={onClose}>
      <form onSubmit={handleSubmit} className="space-y-3">
        <FormField label="Nama UMKM" htmlFor="umkm-nama">
          <TextInput id="umkm-nama" value={values.name} onChange={set("name")} required placeholder="Contoh: Kopi Laris" />
        </FormField>
        <FormField label="Telepon" htmlFor="umkm-telepon">
          <TextInput id="umkm-telepon" type="tel" value={values.phone} onChange={set("phone")} placeholder="08123456789" />
        </FormField>
        <FormField label="Alamat" htmlFor="umkm-alamat">
          <TextInput id="umkm-alamat" value={values.address} onChange={set("address")} placeholder="Jl. Merdeka No. 10" />
        </FormField>
        <DialogActions onCancel={onClose} submitLabel="Simpan UMKM" className="pt-2" />
      </form>
    </Modal>
  );
}
