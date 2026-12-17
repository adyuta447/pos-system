import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface FlipCardFaceProps {
  back?: boolean;
  active: boolean;
  className?: string;
  children: ReactNode;
}

export default function FlipCardFace({ back = false, active, className, children }: FlipCardFaceProps) {
  return (
    <div
      inert={!active}
      className={cn(
        "[backface-visibility:hidden] [grid-area:1/1] transition-[visibility] delay-[450ms] duration-0",
        back && "[transform:rotateY(180deg)]",
        active ? "visible" : "invisible",
        className,
      )}
    >
      {children}
    </div>
  );
}
