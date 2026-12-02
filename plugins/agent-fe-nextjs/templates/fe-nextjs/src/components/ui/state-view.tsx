import type { ReactNode } from 'react';
import { StateArt, type StateKind } from '@/components/ui/state-art';

/* `panel` stands in a page region for what it replaces; `plain` fills a whole route. */
const STATE_VARIANT = {
  panel:
    'flex flex-col items-center gap-1 rounded-2xl border border-dashed border-neutral-300 bg-white px-6 py-10 text-center dark:border-neutral-700 dark:bg-neutral-900',
  plain: 'flex min-h-dvh flex-col items-center justify-center gap-1 px-6 py-8 text-center',
};

interface StateViewProps {
  /** What the block stands for: nothing yet, nothing matches, or a request that failed. */
  kind: StateKind;
  /** What happened, in the reader's words. Required: the picture is decorative. */
  title: string;
  /** What to do next, in a sentence or two. */
  description?: string;
  /** The way out: a retry, a reset of the filters, or the create action. */
  action?: ReactNode;
  /** Your own picture in place of the drawn one, in the same box. */
  art?: ReactNode;
  /** `panel` inside a page region, `plain` for a whole route such as `error.tsx`. */
  variant?: keyof typeof STATE_VARIANT;
}

/** UI: StateView
 * The block a list or a screen shows when it has nothing to show or could not load: a picture, a
 * title, what to do next and a way out (.claude/rules/web/state-views.md). An error is announced
 * as an alert, the other kinds as a status.
 */
export function StateView({
  kind,
  title,
  description,
  action,
  art,
  variant = 'panel',
}: StateViewProps) {
  return (
    <div
      role={kind === 'error' ? 'alert' : 'status'}
      className={STATE_VARIANT[variant]}
    >
      <div
        aria-hidden="true"
        className="mb-3 size-28 text-neutral-400 dark:text-neutral-500"
      >
        {art ?? <StateArt kind={kind} />}
      </div>
      <h2 className="text-xl font-semibold text-neutral-900 dark:text-neutral-50">{title}</h2>
      {description ? (
        <p className="max-w-sm text-sm leading-relaxed text-neutral-600 dark:text-neutral-400">
          {description}
        </p>
      ) : null}
      {action ? <div className="mt-4">{action}</div> : null}
    </div>
  );
}
