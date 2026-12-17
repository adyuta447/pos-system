import { cn } from "@/lib/cn";

interface CarouselDotsProps {
  labels: string[];
  active: number;
  onSelect: (index: number) => void;
  className?: string;
}

export default function CarouselDots({ labels, active, onSelect, className }: CarouselDotsProps) {
  return (
    <div className={cn("flex gap-2", className)}>
      {labels.map((label, index) => (
        <button
          key={label}
          type="button"
          onClick={() => onSelect(index)}
          aria-label={label}
          aria-current={index === active}
          className={cn(
            "h-2 cursor-pointer rounded-full transition-all duration-300",
            index === active ? "w-6 bg-lp-primary" : "w-2 bg-lp-border",
          )}
        />
      ))}
    </div>
  );
}
