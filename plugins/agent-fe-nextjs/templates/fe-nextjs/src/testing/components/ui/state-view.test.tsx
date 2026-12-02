/**
 * Unit tests for the state block: how each kind is announced, and what it draws and leaves out.
 * Rendered to a string, so they need no DOM (.claude/rules/web/state-views.md).
 * @vitest-environment node
 */
import { renderToStaticMarkup } from 'react-dom/server';
import { describe, expect, test } from 'vitest';
import { StateView } from '@/components/ui/state-view';

describe('StateView', () => {
  test('announces an error as an alert and the other kinds as a status', () => {
    expect(
      renderToStaticMarkup(
        <StateView
          kind="error"
          title="The list did not load"
        />,
      ),
    ).toContain('role="alert"');
    expect(
      renderToStaticMarkup(
        <StateView
          kind="empty"
          title="No members yet"
        />,
      ),
    ).toContain('role="status"');
    expect(
      renderToStaticMarkup(
        <StateView
          kind="no-match"
          title="No one matches"
        />,
      ),
    ).toContain('role="status"');
  });

  test('carries the meaning in the title, with its picture hidden from assistive technology', () => {
    const html = renderToStaticMarkup(
      <StateView
        kind="empty"
        title="No members yet"
      />,
    );

    expect(html).toContain('<h2');
    expect(html).toContain('No members yet');
    expect(html).toContain('aria-hidden="true"');
    expect(html).toContain('<svg');
  });

  test('draws a picture passed as art in place of its own', () => {
    const html = renderToStaticMarkup(
      <StateView
        kind="error"
        title="The list did not load"
        art={<span>custom picture</span>}
      />,
    );

    expect(html).toContain('custom picture');
    expect(html).not.toContain('<svg');
  });

  test('renders the description and the action only when they are given', () => {
    const bare = renderToStaticMarkup(
      <StateView
        kind="no-match"
        title="No one matches"
      />,
    );
    const full = renderToStaticMarkup(
      <StateView
        kind="no-match"
        title="No one matches"
        description="Try another name, or clear the role filter."
        action={<button type="button">Clear Filters</button>}
      />,
    );

    expect(bare).not.toContain('<p');
    expect(bare).not.toContain('<button');
    expect(full).toContain('Try another name, or clear the role filter.');
    expect(full).toContain('Clear Filters');
  });

  test('fills the route in its plain variant and sits in a dashed panel otherwise', () => {
    expect(
      renderToStaticMarkup(
        <StateView
          kind="error"
          title="This page did not load"
          variant="plain"
        />,
      ),
    ).toContain('min-h-dvh');
    expect(
      renderToStaticMarkup(
        <StateView
          kind="error"
          title="The list did not load"
        />,
      ),
    ).toContain('border-dashed');
  });
});
