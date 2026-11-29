import Image from "next/image";

/** Blur warna-warni di belakang navbar dan hero, dipakai landing dan login. */
export function HeroBackdrop() {
  return (
    <div aria-hidden className="pointer-events-none absolute inset-x-0 top-0 h-[598px]">
      <Image src="/landing/hero-bg.webp" alt="" fill priority sizes="100vw" className="object-cover opacity-70 grayscale" />
    </div>
  );
}
