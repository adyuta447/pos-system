import FeatureCard from "@/components/molecules/FeatureCard";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { FEATURES } from "@/config/landing";
import type { CSSProperties } from "react";

export function FeaturesSection() {
  return (
    <section
      id="fitur"
      className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20"
    >
      <SectionTitle title="Fitur yang Dipakai Setiap Hari">
        Semua gambar di bawah adalah tampilan asli dashboard Bayarin yang
        dipakai admin cabang dan owner.
      </SectionTitle>

      <ul className="mx-auto mt-20 flex max-w-[1312px] flex-col gap-8">
        {FEATURES.map((feature, i) => (
          <FeatureCard
            key={feature.title}
            feature={feature}
            style={{ "--i": i } as CSSProperties}
          />
        ))}
      </ul>
    </section>
  );
}
