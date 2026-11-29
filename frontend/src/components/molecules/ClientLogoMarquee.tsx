import Image from "next/image";
import type { ClientLogo } from "@/config/landing";

interface ClientLogoMarqueeProps {
  logos: ClientLogo[];
}

/** Baris logo yang bergulir terus. Daftar digandakan supaya putarannya tanpa jeda. */
export function ClientLogoMarquee({ logos }: ClientLogoMarqueeProps) {
  return (
    <div className="w-full overflow-hidden [mask-image:linear-gradient(90deg,transparent,#000_10%,#000_90%,transparent)]">
      <ul className="animate-marquee flex w-max items-center gap-6">
        {[...logos, ...logos].map((logo, i) => {
          const duplicate = i >= logos.length;
          return (
            <li key={i} aria-hidden={duplicate} className="shrink-0 px-6 py-2">
              <Image
                src={logo.src}
                alt={duplicate ? "" : "Logo pelanggan"}
                width={logo.width}
                height={30}
                className="h-[30px] w-auto opacity-60 grayscale transition hover:opacity-100 hover:grayscale-0"
              />
            </li>
          );
        })}
      </ul>
    </div>
  );
}
