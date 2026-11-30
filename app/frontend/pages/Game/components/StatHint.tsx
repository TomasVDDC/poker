import { useRef, useState, type PointerEvent } from "react";
import { Popover } from "radix-ui";
import { Info } from "lucide-react";
import type { HandStatColumn } from "./HandStatsTable";

// A stat's label that explains the stat on hover (mouse) or tap (touch).
export function StatHint({
  column,
  className = "",
}: {
  column: HandStatColumn;
  className?: string;
}) {
  const [open, setOpen] = useState(false);
  const hovering = useRef(false);
  // Only a real mouse opens it on hover: touch screens fake a hover before the
  // tap, which would open it and let the tap close it straight away.
  const hover = (next: boolean) => (e: PointerEvent) => {
    if (e.pointerType !== "mouse") return;
    hovering.current = next;
    setOpen(next);
  };
  // A click while the mouse is on the label would otherwise close what hovering opened.
  const toggle = (next: boolean) => {
    if (next || !hovering.current) setOpen(next);
  };

  return (
    <Popover.Root open={open} onOpenChange={toggle}>
      <Popover.Trigger asChild>
        <button
          type="button"
          onPointerEnter={hover(true)}
          onPointerLeave={hover(false)}
          className={`inline-flex items-center gap-1 cursor-help underline decoration-dotted decoration-gray-400 underline-offset-4 ${className}`}
        >
          {column.label}
          <Info className="size-3.5 shrink-0 text-gray-400" aria-hidden />
        </button>
      </Popover.Trigger>
      <Popover.Portal>
        <Popover.Content
          side="top"
          sideOffset={6}
          collisionPadding={12}
          onOpenAutoFocus={(e) => e.preventDefault()}
          className="z-50 max-w-72 rounded-md bg-gray-900 px-3 py-2 text-left text-xs leading-5 font-normal text-white shadow-lg"
        >
          <p className="font-semibold">{column.name}</p>
          <p>{column.meaning}</p>
          {column.reading && <p className="mt-1 text-gray-300">{column.reading}</p>}
          <Popover.Arrow className="fill-gray-900" />
        </Popover.Content>
      </Popover.Portal>
    </Popover.Root>
  );
}
