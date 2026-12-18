import { useSyncExternalStore } from 'react'

export const messages = {
  en: {
    screenRecording: 'Screen Recording', accessibility: 'Accessibility',
    inputMonitoring: 'Input Monitoring', fullDiskAccess: 'Full Disk Access',
    manual: 'Check manually', settings: 'Open Settings',
    unknown: 'Unknown', granted: 'Allowed', required: 'Required', manage: 'Manage', grant: 'Grant access',
  },
  'zh-Hans': {
    screenRecording: '屏幕录制权限', accessibility: '辅助功能权限',
    inputMonitoring: '输入监控', fullDiskAccess: '完全磁盘访问权限',
    manual: '需手动确认', settings: '打开设置',
    unknown: '待检测', granted: '已授权', required: '待授权', manage: '管理权限', grant: '去授权',
  },
  'zh-Hant': {
    screenRecording: '螢幕錄製權限', accessibility: '輔助使用權限',
    inputMonitoring: '輸入監控', fullDiskAccess: '完整磁碟取用權限',
    manual: '需手動確認', settings: '打開設定',
    unknown: '待檢查', granted: '已授權', required: '待授權', manage: '管理權限', grant: '前往授權',
  },
  ja: {
    screenRecording: '画面収録', accessibility: 'アクセシビリティ',
    inputMonitoring: '入力監視', fullDiskAccess: 'フルディスクアクセス',
    manual: '手動で確認', settings: '設定を開く',
    unknown: '未確認', granted: '許可済み', required: '未許可', manage: '管理', grant: '許可する',
  },
  ko: {
    screenRecording: '화면 기록', accessibility: '손쉬운 사용',
    inputMonitoring: '입력 모니터링', fullDiskAccess: '전체 디스크 접근',
    manual: '직접 확인', settings: '설정 열기',
    unknown: '확인 전', granted: '허용됨', required: '허용 필요', manage: '관리', grant: '허용하기',
  },
  fr: {
    screenRecording: 'Enregistrement de l’écran', accessibility: 'Accessibilité',
    inputMonitoring: 'Surveillance de la saisie', fullDiskAccess: 'Accès complet au disque',
    manual: 'À vérifier', settings: 'Ouvrir les réglages',
    unknown: 'Inconnu', granted: 'Autorisé', required: 'Requis', manage: 'Gérer', grant: 'Autoriser',
  },
  de: {
    screenRecording: 'Bildschirmaufnahme', accessibility: 'Bedienungshilfen',
    inputMonitoring: 'Eingabeüberwachung', fullDiskAccess: 'Festplattenvollzugriff',
    manual: 'Manuell prüfen', settings: 'Einstellungen öffnen',
    unknown: 'Unbekannt', granted: 'Erlaubt', required: 'Erforderlich', manage: 'Verwalten', grant: 'Erlauben',
  },
  es: {
    screenRecording: 'Grabación de pantalla', accessibility: 'Accesibilidad',
    inputMonitoring: 'Monitorización de entrada', fullDiskAccess: 'Acceso total al disco',
    manual: 'Comprobar manualmente', settings: 'Abrir ajustes',
    unknown: 'Sin comprobar', granted: 'Permitido', required: 'Pendiente', manage: 'Gestionar', grant: 'Autorizar',
  },
}

type Locale = keyof typeof messages

export function resolveLocale(languages: readonly string[]): Locale {
  for (const tag of languages) {
    const [language, scriptOrRegion] = tag.toLowerCase().replace(/_/g, '-').split('-')
    if (language === 'zh') {
      return ['hant', 'tw', 'hk', 'mo'].includes(scriptOrRegion) ? 'zh-Hant' : 'zh-Hans'
    }
    if (Object.prototype.hasOwnProperty.call(messages, language)) return language as Locale
  }
  return 'en'
}

function systemLocale(): Locale {
  if (typeof navigator === 'undefined') return 'en'
  return resolveLocale(navigator.languages?.length ? navigator.languages : [navigator.language || 'en'])
}

function subscribe(notify: () => void) {
  if (typeof window === 'undefined') return () => {}
  window.addEventListener('languagechange', notify)
  return () => window.removeEventListener('languagechange', notify)
}

export function useLocale(override?: string) {
  const system = useSyncExternalStore(subscribe, systemLocale, () => 'en' as const)
  return override ? resolveLocale([override]) : system
}
