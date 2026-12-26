import { useRef, useState } from "react";
import * as AlertDialog from "@radix-ui/react-alert-dialog";
import { errorText } from "./client";

export default function CancellationDialog({ label, description, disabled, onConfirm, focusAfter,
  title = "Cancel this reservation?", dismissLabel = "Keep booking", confirmLabel = "Confirm cancellation",
  pendingLabel = "Cancelling…" }: {
  label: string; description: string; disabled: boolean; onConfirm: () => Promise<void>; focusAfter: () => void;
  title?: string; dismissLabel?: string; confirmLabel?: string; pendingLabel?: string;
}) {
  const [open, setOpen] = useState(false);
  const [pending, setPending] = useState(false);
  const [error, setError] = useState("");
  const completed = useRef(false);

  async function confirm() {
    if (pending) return;
    setPending(true);
    setError("");
    try {
      await onConfirm();
      completed.current = true;
      setOpen(false);
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setPending(false);
    }
  }

  return <AlertDialog.Root open={open} onOpenChange={next => {
    if (pending) return;
    setError("");
    setOpen(next);
  }}>
    <AlertDialog.Trigger asChild><button type="button" disabled={disabled}>{label}</button></AlertDialog.Trigger>
    <AlertDialog.Portal>
      <AlertDialog.Overlay className="dialog-overlay" />
      <AlertDialog.Content className="dialog-panel" onEscapeKeyDown={event => {
        if (pending) event.preventDefault();
      }} onCloseAutoFocus={event => {
        if (completed.current) {
          event.preventDefault();
          focusAfter();
        }
      }}>
        <AlertDialog.Title>{title}</AlertDialog.Title>
        <AlertDialog.Description>{description}</AlertDialog.Description>
        {error && <p className="feedback error" role="alert">{error}</p>}
        <div className="dialog-actions">
          <AlertDialog.Cancel asChild><button type="button" disabled={pending}>{dismissLabel}</button></AlertDialog.Cancel>
          <button type="button" className="danger" aria-disabled={pending || undefined} onClick={() => void confirm()}>
            {pending ? pendingLabel : confirmLabel}
          </button>
        </div>
      </AlertDialog.Content>
    </AlertDialog.Portal>
  </AlertDialog.Root>;
}
