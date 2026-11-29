import Image from "next/image";
import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface CheckItemProps {
  children: ReactNode;
  /** "circle" untuk daftar fitur harga, "solid" untuk daftar solusi. */
  icon?: "solid" | "circle" | "circle-white";
  className?: string;
}

const ICONS = {
  solid: { src: "/landing/check.svg", size: 22 },
  circle: { src: "/landing/check-circle.svg", size: 24 },
  "circle-white": { src: "/landing/check-circle-white.svg", size: 24 },
};

export function CheckItem({ children, icon = "solid", className }: CheckItemProps) {
  const { src, size } = ICONS[icon];
  return (
    <li className={cn("flex gap-4", icon === "solid" ? "items-center" : "items-start", className)}>
      <Image src={src} alt="" width={size} height={size} className={cn(icon !== "circle-white" && "grayscale")} />
      <span className="text-[16px] leading-[1.5] tracking-[-0.01em]">{children}</span>
    </li>
  );
}
