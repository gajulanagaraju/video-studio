"use client";

import { useEffect, useRef } from "react";
import styles from "./HeroSection.module.css";

export default function HeroSection() {
  const sectionRef = useRef<HTMLElement>(null);

  useEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    let raf = 0;

    const update = () => {
      const rect = section.getBoundingClientRect();
      // 0 when top of section is at viewport top, 1 when fully scrolled past
      const progress = Math.max(0, Math.min(1, -rect.top / rect.height));
      section.style.setProperty("--sp", progress.toFixed(4));
    };

    const onScroll = () => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(update);
    };

    // Set initial value so CSS vars are populated before first scroll
    update();

    window.addEventListener("scroll", onScroll, { passive: true });
    return () => {
      window.removeEventListener("scroll", onScroll);
      cancelAnimationFrame(raf);
    };
  }, []);

  return (
    <section
      ref={sectionRef}
      className={styles.hero}
      style={{ "--sp": "0" } as React.CSSProperties}
    >
      {/* Video layer — slight scale on scroll for depth without jank */}
      <div className={styles.videoWrap}>
        <video
          autoPlay
          muted
          loop
          playsInline
          poster="/media/hero-poster.jpg"
          preload="metadata"
          className={styles.video}
        >
          {/* WebM first: smaller file, better quality at same bitrate */}
          <source src="/media/hero-loop.webm" type="video/webm" />
          <source src="/media/hero-loop.mp4" type="video/mp4" />
        </video>
      </div>

      {/* Gradient overlay — bottom-heavy for readable text */}
      <div className={styles.overlay} aria-hidden />

      {/* Content — rises slightly on scroll */}
      <div className={styles.content}>
        <h1 className={styles.headline}>Your Story Moves</h1>
        <p className={styles.sub}>AI-generated motion. Crafted for the web.</p>
        <a href="#work" className={styles.cta}>
          See the work
        </a>
      </div>
    </section>
  );
}
