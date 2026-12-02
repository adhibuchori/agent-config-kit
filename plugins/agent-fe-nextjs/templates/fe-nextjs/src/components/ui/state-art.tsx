import type { ReactNode } from 'react';

/** What a state block stands for: nothing yet, nothing matches, or a request that failed. */
export type StateKind = 'empty' | 'no-match' | 'error';

/* One line drawing per kind, on a 96 by 96 grid, in the current text colour: an open tray with
   nothing in it, a magnifier over lines it did not find, and a cable that came apart. They are a
   starting point. Replace them with your own illustrations (.claude/rules/web/state-views.md V12). */
const STATE_ART: Record<StateKind, ReactNode> = {
  empty: (
    <>
      <path d="M14 52l12-28h44l12 28" />
      <path d="M14 52v22a6 6 0 0 0 6 6h56a6 6 0 0 0 6-6V52" />
      <path d="M14 52h20a14 14 0 0 0 28 0h20" />
      <path
        d="M48 8v8M34 12l3 6M62 12l-3 6"
        opacity="0.55"
      />
    </>
  ),
  'no-match': (
    <>
      <circle
        cx="42"
        cy="42"
        r="24"
      />
      <path d="M60 60l22 22" />
      <path
        d="M32 36h20M32 46h12"
        opacity="0.55"
      />
    </>
  ),
  error: (
    <>
      <path d="M10 60h18l8-8" />
      <path d="M86 36H68l-8 8" />
      <rect
        x="34"
        y="42"
        width="14"
        height="22"
        rx="4"
        transform="rotate(-45 41 53)"
      />
      <rect
        x="48"
        y="32"
        width="14"
        height="22"
        rx="4"
        transform="rotate(-45 55 43)"
      />
      <path
        d="M46 18v8M32 22l4 7M60 78v-8M72 74l-4-7"
        opacity="0.55"
      />
    </>
  ),
};

interface StateArtProps {
  /** Which of the three pictures to draw. */
  kind: StateKind;
}

/** UI: StateArt
 * The picture a state block shows: one of three line drawings, sized by the box around it.
 */
export function StateArt({ kind }: StateArtProps) {
  return (
    <svg
      viewBox="0 0 96 96"
      fill="none"
      stroke="currentColor"
      strokeWidth="3"
      strokeLinecap="round"
      strokeLinejoin="round"
      className="size-full"
    >
      {STATE_ART[kind]}
    </svg>
  );
}
