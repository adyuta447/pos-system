import { useEffect } from "react";
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { SplitText } from "gsap/SplitText";
import { ease, isTouch, prefersReducedMotion } from "@/engine/env";
import { initScroll } from "@/engine/scroll";

gsap.registerPlugin(ScrollTrigger, SplitText);

type Cleanup = () => void;
const $ = <T extends HTMLElement = HTMLElement>(
  sel: string,
  root: ParentNode = document,
) => root.querySelector<T>(sel);
const $$ = <T extends HTMLElement = HTMLElement>(
  sel: string,
  root: ParentNode = document,
) => [...root.querySelectorAll<T>(sel)];

// Jam struk: waktu Jakarta saat ini, format struk (09:41:07).
const now = () =>
  new Date()
    .toLocaleTimeString("id-ID", {
      hour: "2-digit",
      minute: "2-digit",
      second: "2-digit",
      hour12: false,
      timeZone: "Asia/Jakarta",
    })
    .replace(/\./g, ":");

/** Jeda reveal dari variabel --reveal-delay (lib/reveal.ts), dalam detik. */
const delayOf = (el: HTMLElement) =>
  parseFloat(el.style.getPropertyValue("--reveal-delay") || "0") / 1000;

/** Teks dipecah lalu naik dari balik masker. Intro: dimainkan oleh timeline hero; lainnya: saat masuk layar. */
function splitReveal(el: HTMLElement, intro?: gsap.core.Timeline, at = 0) {
  const type = (el.dataset.split || "lines") as "lines" | "words" | "chars";
  // `started`: animasi sudah dipicu. autoSplit bisa memecah ulang (font selesai dimuat, resize) di tengah animasi;
  // tween pengganti harus langsung jalan, bukan menunggu pemicu intro yang sudah lewat.
  const state = { done: false, started: !intro };
  intro?.add(() => void (state.started = true), at);
  SplitText.create(el, {
    type: type === "lines" ? "lines" : `lines,${type}`,
    mask: type === "chars" ? "lines" : type,
    linesClass: "split-line",
    wordsClass: "split-word",
    autoSplit: true,
    onSplit(self) {
      gsap.set(el, { visibility: "visible" });
      if (state.done) return;
      const targets =
        type === "lines"
          ? self.lines
          : type === "words"
            ? self.words
            : self.chars;
      const tween = gsap.from(targets, {
        yPercent: 115,
        rotate: type === "chars" ? 0 : 3,
        duration: type === "chars" ? 1 : 1.2,
        stagger: type === "chars" ? 0.035 : type === "words" ? 0.06 : 0.1,
        ease: ease.out,
        paused: !state.started,
        onComplete: () => void (state.done = true),
        scrollTrigger: intro
          ? undefined
          : { trigger: el, start: "top 85%", once: true },
      });
      if (!state.started) intro?.add(() => void tween.play(), at);
      return tween;
    },
  });
}

/**
 * Konsep "Struk" di hero. Satu variabel (progress scroll frame dashboard) menggerakkan semuanya:
 * struk tercetak penuh sampai baris LUNAS, disobek, lalu meluncur masuk ke baris INV yang sama di screenshot
 * dashboard, dan baris itu tersorot. Input diam (ticker): kertas bergoyang pelan, jam struk berdetak, lampu berkedip.
 */
function initStruk(intro: gsap.core.Timeline, wide: boolean): Cleanup {
  const frame = $("[data-hero-shot]");
  const feed = $("[data-struk-feed]");
  const hang = $("[data-struk-hang]");
  const paper = $("[data-struk]");
  const slot = $("[data-struk-slot]");
  const hit = $("[data-hit]");
  const clock = $("[data-clock]");
  const led = $("[data-led]");
  if (!frame || !feed || !hang || !paper || !slot || !hit) return () => {};

  const H = () => paper.offsetHeight;
  // Layar lebar: intro mencetak setengah, sisanya tercetak lewat scroll.
  // Layar kecil (struk dan frame bertumpuk vertikal): intro mencetak penuh, jadi tidak ada ruang kosong di atas struk.
  // Di semua ukuran struk lalu disobek dan meluncur masuk ke baris INV di dashboard.
  const PRINTED = wide ? 0.5 : 1;
  gsap.set(hit, { autoAlpha: 0 });
  // Kertas keluar ke atas dari celah printer dalam langkah kecil, seperti printer thermal.
  gsap.set(feed, { y: () => H() * PRINTED, visibility: "visible" });
  intro.to(
    feed,
    {
      y: 0,
      duration: wide ? 2.4 : 3.2,
      ease: wide ? "steps(24)" : "steps(32)",
    },
    0.9,
  );
  // Titik waktu di timeline scroll: layar lebar memakai awal timeline untuk sisa cetakan.
  const t = wide
    ? { tear: 0.38, fly: 0.46, fade: 0.8, hit: 0.82 }
    : { tear: 0, fly: 0.1, fade: 0.68, hit: 0.72 };

  // Jarak dari pusat struk (saat tercetak penuh) ke baris INV; diukur dari elemen yang tidak ikut bergerak.
  // Printer bisa dimiringkan (CSS rotate): hitung di koordinat layar, lalu putar balik ke koordinat kertas.
  const printer = feed.closest<HTMLElement>("[data-printer]");
  const toHit = () => {
    const deg =
      parseFloat(printer ? getComputedStyle(printer).rotate : "0") || 0;
    const a = (deg * Math.PI) / 180;
    const s = slot.getBoundingClientRect();
    const r = hit.getBoundingClientRect();
    // Pusat kertas saat tercetak penuh: di atas pusat celah, sejauh setengah tinggi kertas, searah kemiringan.
    const up = slot.offsetHeight / 2 + H() / 2 - 8;
    const px = s.left + s.width / 2 + Math.sin(a) * up;
    const py = s.top + s.height / 2 - Math.cos(a) * up;
    const dx = r.left + r.width * 0.3 - px;
    const dy = r.top + r.height / 2 - py;
    return {
      x: dx * Math.cos(a) + dy * Math.sin(a),
      y: -dx * Math.sin(a) + dy * Math.cos(a),
    };
  };
  const tl = gsap.timeline({
    scrollTrigger: {
      trigger: frame,
      // Jarak scroll panjang + scrub lambat: cetak, sobek, dan luncur terasa pelan.
      start: wide ? "top 85%" : "top 90%",
      end: wide ? "top -25%" : "top -5%",
      scrub: 1.6,
      invalidateOnRefresh: true,
    },
    defaults: { ease: "none" },
  });
  if (wide)
    tl.fromTo(
      paper,
      { y: () => H() * (1 - PRINTED) },
      { y: 0, duration: 0.35 },
      0,
    );
  tl
    // Disobek: kertas ditarik sedikit ke atas dan miring, seperti kasir menyobek di pisau printer.
    .to(
      paper,
      { y: -14, rotation: 2.5, duration: 0.06, ease: ease.soft },
      t.tear,
    )
    // Setelah lepas, kertas tidak lagi terpotong celah printer saat meluncur turun.
    .set(feed.parentElement, { clipPath: "none" }, t.fly - 0.02)
    // Saat diam struk berada di belakang judul (h1 tetap terbaca); saat meluncur ia naik ke depan frame dashboard.
    .set(printer, { zIndex: 30 }, t.fly - 0.02)
    .to(
      paper,
      {
        x: () => toHit().x,
        y: () => toHit().y,
        scale: 0.12,
        rotation: -8,
        duration: t.fade - t.fly,
        ease: "power2.inOut",
      },
      t.fly,
    )
    .to(paper, { autoAlpha: 0, duration: 0.05 }, t.fade)
    .fromTo(
      hit,
      { autoAlpha: 0, scaleX: 1.05 },
      { autoAlpha: 1, scaleX: 1, duration: 0.12, ease: ease.out },
      t.hit,
    );

  return idle(
    feed.closest<HTMLElement>("[data-printer]") ?? frame,
    hang,
    clock,
    led,
  );
}

/** Gerak diam struk: kertas bergoyang pelan, jam berdetak, lampu printer berkedip. Berhenti saat hero di luar layar. */
function idle(
  trigger: HTMLElement,
  hang: HTMLElement,
  clock: HTMLElement | null,
  led: HTMLElement | null,
): Cleanup {
  let active = true;
  let last = "";
  const st = ScrollTrigger.create({
    trigger,
    start: "top bottom",
    end: "bottom top",
    onToggle: (s) => (active = s.isActive),
  });
  const tick = (time: number) => {
    if (!active) return;
    gsap.set(hang, { rotation: Math.sin(time * 0.9) * 0.8 });
    const t = now();
    if (clock && t !== last) clock.textContent = last = t;
  };
  gsap.ticker.add(tick);
  const blink = led
    ? gsap.to(led, {
        opacity: 0.3,
        duration: 0.9,
        repeat: -1,
        yoyo: true,
        ease: "sine.inOut",
      })
    : null;
  return () => {
    st.kill();
    blink?.kill();
    gsap.ticker.remove(tick);
  };
}

/** Tombol magnetis: condong mengikuti pointer, kembali dengan pegas saat ditinggal. */
function initMagnetic(): Cleanup {
  if (isTouch()) return () => {};
  const offs = $$("[data-magnetic]").map((el) => {
    const x = gsap.quickTo(el, "x", { duration: 0.6, ease: "power3.out" });
    const y = gsap.quickTo(el, "y", { duration: 0.6, ease: "power3.out" });
    const move = (e: PointerEvent) => {
      const r = el.getBoundingClientRect();
      x((e.clientX - (r.left + r.width / 2)) * 0.35);
      y((e.clientY - (r.top + r.height / 2)) * 0.35);
    };
    const leave = () => {
      gsap.to(el, { x: 0, y: 0, duration: 0.9, ease: "elastic.out(1, 0.4)" });
    };
    el.addEventListener("pointermove", move);
    el.addEventListener("pointerleave", leave);
    return () => {
      el.removeEventListener("pointermove", move);
      el.removeEventListener("pointerleave", leave);
    };
  });
  return () => offs.forEach((off) => off());
}

/** Marquee logo: berjalan terus, makin cepat (dan berbalik arah) mengikuti kecepatan scroll. */
function initMarquee() {
  $$(".animate-marquee").forEach((track) => {
    track.classList.remove("animate-marquee");
    const loop = gsap.to(track, {
      xPercent: -50,
      duration: 40,
      ease: "none",
      repeat: -1,
    });
    ScrollTrigger.create({
      onUpdate: (self) => {
        const v = self.getVelocity();
        const dir = v < 0 ? -1 : 1;
        gsap.to(loop, {
          timeScale: dir * (1 + Math.min(Math.abs(v) / 250, 6)),
          duration: 0.3,
          overwrite: true,
        });
        gsap.to(loop, {
          timeScale: dir,
          duration: 1.2,
          delay: 0.3,
          overwrite: false,
        });
      },
    });
  });
}

/**
 * Dipasang sekali di landing dan demo: scroll halus Lenis yang digerakkan ticker GSAP, intro hero,
 * reveal teks dan blok, tumpukan kartu fitur, marquee, tombol magnetis, dan konsep struk. Semua di-revert saat keluar.
 */
export function useLandingMotion() {
  useEffect(() => {
    // Ponsel: address bar yang muncul/hilang mengubah tinggi layar; jangan hitung ulang posisi (animasi tidak meloncat).
    ScrollTrigger.config({ ignoreMobileResize: true });
    const stopScroll = initScroll();
    const reduce = prefersReducedMotion();
    // Versi animasi dipilih sekali saat halaman dibuka: desktop penuh, ponsel/tablet ringan.
    const desktop = matchMedia("(min-width: 1024px)").matches;
    const wide = matchMedia("(min-width: 1280px)").matches; // printer mengapit judul, cukup ruang untuk luncuran struk
    const cleanups: Cleanup[] = [];
    // Ada dua struk (printer layar lebar dan struk statis layar kecil); keduanya diberi jam sekarang.
    document
      .querySelectorAll("[data-clock]")
      .forEach((clock) => (clock.textContent = now()));

    const ctx = gsap.context(() => {
      // Blok .reveal: naik (desktop: juga dari buram ke tajam; blur dilewati di ponsel karena berat untuk GPU).
      // CSS menyembunyikannya sebelum JS (globals.css), jadi tanpa kedip.
      $$(".reveal").forEach((el) => {
        el.classList.add("is-visible");
        if (reduce) return;
        gsap.fromTo(
          el,
          desktop
            ? { autoAlpha: 0, y: 56, filter: "blur(10px)" }
            : { autoAlpha: 0, y: 56, scale: 0.96 },
          {
            autoAlpha: 1,
            y: 0,
            scale: 1,
            ...(desktop && { filter: "blur(0px)" }),
            duration: desktop ? 1.3 : 1.1,
            ease: ease.out,
            delay: desktop ? delayOf(el) : Math.min(delayOf(el), 0.2),
            clearProps: "transform,filter,scale",
            scrollTrigger: {
              trigger: el,
              start: desktop ? "top 90%" : "top 92%",
              once: true,
            },
          },
        );
      });
      if (reduce) {
        gsap.set("[data-intro], [data-split], [data-struk-feed]", {
          visibility: "visible",
        });
        return;
      }

      // Intro hero: label, judul per kata dari balik masker, teks, tombol, lalu frame dashboard naik dengan tilt 3D.
      const intro = gsap.timeline({ delay: 0.15 });
      const introEls = $$("[data-intro]");
      gsap.set(introEls, { visibility: "visible" });
      for (const el of introEls) {
        if (el.hasAttribute("data-split")) continue;
        if (el.hasAttribute("data-hero-frame")) {
          intro.from(
            el,
            {
              y: desktop ? 160 : 60,
              rotateX: desktop ? 22 : 14,
              autoAlpha: 0,
              transformPerspective: 1600,
              transformOrigin: "50% 0%",
              duration: desktop ? 1.8 : 1.2,
              ease: ease.out,
            },
            0.55,
          );
        } else {
          intro.from(
            el,
            { y: 28, autoAlpha: 0, duration: 1.1, ease: ease.out },
            el.querySelector("[data-magnetic]")
              ? 0.6
              : introEls.indexOf(el) * 0.08,
          );
        }
      }
      $$("[data-split]").forEach((el) =>
        splitReveal(el, el.hasAttribute("data-intro") ? intro : undefined, 0.1),
      );
      const illu = $("[data-hero-illu]");
      if (illu)
        intro.from(
          illu,
          { xPercent: -30, autoAlpha: 0, duration: 1.4, ease: ease.out },
          0.7,
        );

      const shot = $("[data-hero-shot]");
      if (shot) {
        gsap.fromTo(
          shot,
          desktop
            ? { rotateX: 16, scale: 0.92, transformOrigin: "50% 0%" }
            : { rotateX: 12, scale: 0.94, transformOrigin: "50% 0%" },
          {
            rotateX: 0,
            scale: 1,
            ease: "none",
            scrollTrigger: {
              trigger: shot,
              start: "top 90%",
              end: "top 40%",
              scrub: 0.6,
            },
          },
        );
      }
      if (illu)
        gsap.to(illu, {
          yPercent: -18,
          ease: "none",
          scrollTrigger: {
            trigger: illu,
            start: "top 60%",
            end: "bottom top",
            scrub: true,
          },
        });
      // Layar kecil: printer disembunyikan, struk statis tanpa animasi cetak.
      cleanups.push(wide ? initStruk(intro, wide) : () => {}, initMagnetic());
      initMarquee();

      // Kartu fitur bertumpuk: kartu yang tertimpa sedikit mengecil (tetap solid, tanpa transparansi);
      // layar di dalamnya bergeser pelan.
      const cards = $$("[data-feature-card]");
      const mm = gsap.matchMedia();
      cleanups.push(() => mm.revert());
      // Aktif di semua ukuran; di ponsel kartu menempel lebih tinggi (navbar mobile lebih pendek) dan mengecil lebih sedikit.
      mm.add(
        { wide: "(min-width: 1024px)", narrow: "(max-width: 1023px)" },
        (c) => {
          const big = !!c.conditions?.wide;
          cards.forEach((card, i) => {
            const next = cards[i + 1];
            // Tiap daftar (Fitur, Langganan) bertumpuk sendiri; kartu terakhir sebuah daftar tidak ikut daftar berikutnya.
            if (!next || next.parentElement !== card.parentElement) return;
            gsap.to(card, {
              scale: big ? 0.9 + i * 0.015 : 0.94 + i * 0.01,
              transformOrigin: "50% 0%",
              ease: "none",
              scrollTrigger: {
                trigger: next,
                start: "top 85%",
                end: "top 25%",
                scrub: true,
              },
            });
          });
        },
      );
      $$("[data-feature-shot]").forEach((img) => {
        gsap.fromTo(
          img,
          { scale: 1.15, yPercent: 4 },
          {
            scale: 1,
            yPercent: 0,
            ease: "none",
            scrollTrigger: {
              trigger: img,
              start: "top bottom",
              end: "center 40%",
              scrub: true,
            },
          },
        );
      });
    });

    return () => {
      cleanups.forEach((fn) => fn());
      ctx.revert();
      stopScroll();
    };
  }, []);
}
