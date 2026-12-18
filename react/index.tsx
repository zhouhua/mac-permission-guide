import { useEffect, useMemo, useSyncExternalStore, type ReactNode } from 'react'
import { createPermissionController, type PermissionAdapter } from './controller.js'
import { messages, useLocale } from './locale.js'
import { feedback, labels, type PermissionKind } from './permissions.js'
import './permission.css'

export type { PermissionKind } from './permissions.js'

export type { PermissionAdapter, PermissionStatus } from './controller.js'

/** Pass a stable adapter (or null on an unsupported platform). */
export function usePermissionGuide(adapter: PermissionAdapter | null) {
  const controller = useMemo(() => createPermissionController(adapter), [adapter])
  const state = useSyncExternalStore(
    controller.subscribe,
    controller.getSnapshot,
    controller.getSnapshot,
  )
  useEffect(() => {
    if (!adapter) return
    window.addEventListener('focus', controller.refresh)
    return () => window.removeEventListener('focus', controller.refresh)
  }, [adapter, controller])
  return { ...state, refresh: controller.refresh, open: controller.open }
}

type Props = {
  guide: ReturnType<typeof usePermissionGuide>
  /** Defaults to the localized name of the permission. */
  label?: string
  /** Optional language tag, e.g. zh-TW. Defaults to the WebView's language preferences. */
  locale?: string
  /** Selects the label only. The adapter determines which permission is requested. */
  permission?: PermissionKind
  icon?: ReactNode
  actionIcon?: ReactNode
  className?: string
}
export function PermissionRow({
  guide, label, locale, permission = 'screenRecording', icon, actionIcon, className = '',
}: Props) {
  const language = useLocale(locale)
  if (guide.status === 'unsupported') return null
  const text = messages[language]
  const title = label ?? (permission === 'screenRecording' || permission === 'accessibility'
    ? text[permission] : labels[permission][language])
  const granted = guide.status === 'granted'
  const status = guide.status === 'guiding' ? 'required' : guide.status
  const state = status === 'unknown' || status === 'required' || status === 'granted'
    ? text[status] : feedback[status][language]
  const action = granted ? text.manage
    : status === 'unknown' || status === 'required' || status === 'requesting'
      ? text.grant : feedback.settings[language]
  return (
    <div lang={language} className={'mpg-row ' + className}>
      {icon}
      <span>{title}</span>
      <small aria-live="polite" data-state={guide.status}>
        {state}
      </small>
      <button
        type="button"
        className="mpg-action"
        aria-label={title + ' · ' + action}
        disabled={guide.opening || status === 'requesting'}
        onClick={guide.open}
      >
        {action}
        {actionIcon}
      </button>
    </div>
  )
}
