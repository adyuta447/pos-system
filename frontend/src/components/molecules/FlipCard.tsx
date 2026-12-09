import type { CSSProperties, MouseEvent, ReactNode, RefObject } from "react";
import FlipCardFace from "@/components/molecules/FlipCardFace";
import { cn } from "@/lib/cn";

interface FlipCardProps {
  innerRef: RefObject<HTMLDivElement | null>;
  flipped: boolean;
  onToggle: () => void;
  front: ReactNode;
  back: ReactNode;
  ariaLabel: string;
  faceClassName?: string;
  className?: string;
  style?: CSSProperties;
}

export default function FlipCard({
  innerRef,
  flipped,
  onToggle,
  front,
  back,
  ariaLabel,
  faceClassName,
  className,
  style,
}: FlipCardProps) {
  const handleClick = (event: MouseEvent<HTMLElement>) => {
    if (!(event.target as HTMLElement).closest("a, button")) onToggle();
  };

  return (
    <article
      style={style}
      aria-label={ariaLabel}
      onClick={handleClick}
      className={cn("flex cursor-pointer flex-col [perspective:1600px]", className)}
    >
      <div ref={innerRef} className="grid aspect-[5/7] flex-1 [transform-style:preserve-3d]">
        <FlipCardFace active={!flipped} className={faceClassName}>
          {front}
        </FlipCardFace>
        <FlipCardFace back active={flipped} className={faceClassName}>
          {back}
        </FlipCardFace>
      </div>
    </article>
  );
}
