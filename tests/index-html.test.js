import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';
import en from '../src/i18n/en.js';
import sv from '../src/i18n/sv.js';

// index.html holds fallback text that shows before the app starts (and for visitors without
// JavaScript). The app replaces most of it with the chosen language, so anything left over in a
// language other than English would only show up briefly and be easy to miss.

const html = readFileSync(resolve(process.cwd(), 'index.html'), 'utf8');
const labels = [...html.matchAll(/\b(?:aria-label|title|placeholder|alt)="([^"]*)"/g)].map(match => match[1]);
const noscript = /<noscript>([\s\S]*?)<\/noscript>/.exec(html)?.[1] ?? '';

describe('index.html fallback text', () => {
  it('is in English: the page language and the visible text', () => {
    expect(html).toMatch(/<html lang="en">/);
    expect(html).not.toMatch(/[åäöÅÄÖ]/);
    expect(noscript.trim()).not.toBe('');
  });

  it('has no label that is a Swedish message of the app', () => {
    const swedishOnly = new Set(
      Object.entries(sv)
        .filter(([key, text]) => typeof text === 'string' && text !== en[key])
        .map(([, text]) => text),
    );
    expect(labels.length).toBeGreaterThan(3);
    expect(labels.filter(label => swedishOnly.has(label))).toEqual([]);
    expect([noscript.trim()].filter(text => swedishOnly.has(text))).toEqual([]);
  });
});
