import { act, create, type ReactTestRenderer } from 'react-test-renderer'
import { afterEach, expect, it, vi } from 'vitest'
import { PermissionRow, type usePermissionGuide } from '../react/index.js'
import { messages, resolveLocale } from '../react/locale.js'
import { feedback, labels } from '../react/permissions.js'

const guide: ReturnType<typeof usePermissionGuide> = {
  status: 'required', opening: false, failed: false, refresh: vi.fn(), open: vi.fn(),
}
let renderer: ReactTestRenderer
afterEach(() => {
  act(() => renderer?.unmount())
  vi.unstubAllGlobals()
})

it('matches the first supported language and respects script over region', () => {
  for (const [tag, locale] of Object.entries({
    zh: 'zh-Hans', 'zh-CN': 'zh-Hans', 'zh-Hans-HK': 'zh-Hans',
    'zh-TW': 'zh-Hant', zh_HK: 'zh-Hant', 'zh-MO': 'zh-Hant', 'zh-Hant-CN': 'zh-Hant',
    'ja-JP': 'ja', 'ko-KR': 'ko', 'de-AT': 'de', 'es-MX': 'es', 'fr-CA': 'fr', 'en-GB': 'en',
  })) {
    expect(resolveLocale(['it-IT', tag, 'en'])).toBe(locale)
  }
  expect(resolveLocale([])).toBe('en')
  expect(resolveLocale(['it'])).toBe('en')
})

it('renders localized labels, controls and accessible names in every language', () => {
  act(() => { renderer = create(<PermissionRow guide={guide} />) })
  for (const [locale, text] of Object.entries(messages)) {
    for (const status of ['required', 'guiding', 'unknown', 'granted'] as const) {
      act(() => renderer.update(<PermissionRow guide={{ ...guide, status }} locale={locale} />))
      const row = renderer.root
      const action = status === 'granted' ? text.manage : text.grant
      expect(row.findByType('div').props.lang).toBe(locale)
      expect(row.findByType('span').children).toEqual([text.screenRecording])
      expect(row.findByType('small').children).toEqual([text[status === 'guiding' ? 'required' : status]])
      expect(row.findByType('button').props['aria-label']).toBe(text.screenRecording + ' · ' + action)
    }
  }
})

it('follows WebView changes without overriding explicit locale or custom labels', () => {
  const events = new EventTarget()
  const navigator = { languages: ['fr-CA'], language: 'zh-TW' }
  vi.stubGlobal('window', events)
  vi.stubGlobal('navigator', navigator)
  act(() => { renderer = create(<PermissionRow guide={guide} permission="accessibility" />) })
  const title = () => renderer.root.findByType('span').children[0]
  expect(title()).toBe('Accessibilité')
  navigator.languages = []
  act(() => { events.dispatchEvent(new Event('languagechange')) })
  expect(title()).toBe('輔助使用權限')
  act(() => renderer.update(<PermissionRow guide={guide} label="自定义" locale="zh" />))
  navigator.languages = ['en']
  act(() => { events.dispatchEvent(new Event('languagechange')) })
  expect(title()).toBe('自定义')
  expect(renderer.root.findByType('button').children).toEqual(['去授权'])
  act(() => renderer.update(<PermissionRow guide={{ ...guide, status: 'unsupported' }} />))
  expect(renderer.toJSON()).toBeNull()
})

it('provides titles for all native entries and distinguishes manual and limited access', () => {
  act(() => { renderer = create(<PermissionRow guide={guide} />) })
  const kinds = Object.keys(labels) as (keyof typeof labels)[]
  expect(kinds).toHaveLength(37)
  for (const kind of kinds) {
    for (const [locale, title] of Object.entries(labels[kind])) {
      expect(title.length).toBeGreaterThan(0)
      act(() => renderer.update(<PermissionRow guide={guide} permission={kind} locale={locale} />))
      expect(renderer.root.findByType('span').children).toEqual([title])
    }
  }
  for (const status of ['requesting', 'manual', 'restricted', 'denied', 'limited'] as const) {
    act(() => renderer.update(<PermissionRow permission="photos" locale="zh" guide={{ ...guide, status }} />))
    expect(renderer.root.findByType('small').children).toEqual([feedback[status]['zh-Hans']])
    expect(renderer.root.findByType('button').props.disabled).toBe(status === 'requesting')
  }
})
