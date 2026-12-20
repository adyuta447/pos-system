import { useState, type FormEvent } from "react";
import type { UserRole } from "@/config/nav";
import type { AdminAccount, BranchItem } from "@/data/mock";

interface AdminSavePayload {
  id?: string;
  name: string;
  email: string;
  role: UserRole;
  branchId: string;
  /** Hanya saat membuat akun baru. */
  password?: string;
}

interface UseAdminFormProps {
  editing: AdminAccount | null;
  branches: BranchItem[];
  currentRole: UserRole;
  onSave: (payload: AdminSavePayload) => void;
  onClose: () => void;
}

/** Sama dengan validasi backend (binding min=6). */
export const MIN_PASSWORD_LENGTH = 6;

const ALL_ROLE_OPTIONS = [
  { value: "branch_admin", label: "Admin Cabang" },
  { value: "owner", label: "Admin Pusat (Owner)" },
  { value: "superadmin", label: "Superadmin Platform" },
];

export function useAdminForm({ editing, branches, currentRole, onSave, onClose }: UseAdminFormProps) {
  const editingBranch = branches.find((b) => b.id === editing?.branchId);
  const umkms = [...new Set(branches.map((b) => b.umkmName))];
  const [name, setName] = useState(editing?.name ?? "");
  const [email, setEmail] = useState(editing?.email ?? "");
  const [password, setPassword] = useState("");
  const [role, setRole] = useState<UserRole>(editing?.role ?? (currentRole === "superadmin" ? "owner" : "branch_admin"));
  const [umkm, setUmkmValue] = useState(editingBranch?.umkmName ?? umkms[0] ?? "");
  const branchesOfUmkm = branches.filter((b) => b.umkmName === umkm);
  const [branchId, setBranchId] = useState(editingBranch?.id ?? branchesOfUmkm[0]?.id ?? "");

  // Ganti UMKM: cabang terpilih harus milik UMKM itu, jadi pilih cabang pertamanya.
  function setUmkm(value: string) {
    setUmkmValue(value);
    setBranchId(branches.find((b) => b.umkmName === value)?.id ?? "");
  }

  function handleSubmit(e: FormEvent) {
    e.preventDefault();
    if (!name.trim() || !email.trim()) return;
    if (!editing && password.length < MIN_PASSWORD_LENGTH) return;
    if (role === "branch_admin" && !branchId) return;
    onSave({
      id: editing?.id,
      name: name.trim(),
      email: email.trim(),
      role,
      branchId: role === "branch_admin" ? branchId : "all",
      password: editing ? undefined : password,
    });
    onClose();
  }

  return {
    name,
    setName,
    email,
    setEmail,
    password,
    setPassword,
    isNew: !editing,
    role,
    setRole: (v: string) => setRole(v as UserRole),
    // Superadmin mendaftarkan owner; owner membuat admin cabang.
    roleOptions: currentRole === "superadmin" ? ALL_ROLE_OPTIONS.filter((o) => o.value === "owner") : ALL_ROLE_OPTIONS.slice(0, 1),
    branchId,
    setBranchId,
    umkm,
    setUmkm,
    umkmOptions: umkms.map((u) => ({ value: u, label: u })),
    branchOptions: branchesOfUmkm.map((b) => ({ value: b.id, label: b.name })),
    handleSubmit,
  };
}
