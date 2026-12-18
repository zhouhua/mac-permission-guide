// Language order mirrors the eight built-in AppKit locales.
function localized(en: string, hans: string, hant: string, ja: string, ko: string, fr: string, de: string, es: string) {
  return { en, 'zh-Hans': hans, 'zh-Hant': hant, ja, ko, fr, de, es }
}

export const labels = {
  inputMonitoring: localized('Input Monitoring', '输入监控', '輸入監控', '入力監視', '입력 모니터링', 'Surveillance de la saisie', 'Eingabeüberwachung', 'Monitorización de entrada'),
  fullDiskAccess: localized('Full Disk Access', '完全磁盘访问权限', '完整磁碟取用權限', 'フルディスクアクセス', '전체 디스크 접근', 'Accès complet au disque', 'Festplattenvollzugriff', 'Acceso total al disco'),
  filesAndFolders: localized('Files and Folders', '文件和文件夹', '檔案與檔案夾', 'ファイルとフォルダ', '파일 및 폴더', 'Fichiers et dossiers', 'Dateien und Ordner', 'Archivos y carpetas'),
  documents: localized('Documents', '文稿', '文件', '書類', '문서', 'Documents', 'Dokumente', 'Documentos'),
  desktop: localized('Desktop', '桌面', '桌面', 'デスクトップ', '데스크탑', 'Bureau', 'Schreibtisch', 'Escritorio'),
  downloads: localized('Downloads', '下载', '下載項目', 'ダウンロード', '다운로드', 'Téléchargements', 'Downloads', 'Descargas'),
  networkVolumes: localized('Network Volumes', '网络宗卷', '網路卷宗', 'ネットワークボリューム', '네트워크 볼륨', 'Volumes réseau', 'Netzwerkvolumes', 'Volúmenes de red'),
  removableVolumes: localized('Removable Volumes', '可移除宗卷', '卸除式卷宗', 'リムーバブルボリューム', '이동식 볼륨', 'Volumes amovibles', 'Wechselmedien', 'Volúmenes extraíbles'),
  automation: localized('Automation', '自动化', '自動化', 'オートメーション', '자동화', 'Automatisation', 'Automation', 'Automatización'),
  localNetwork: localized('Local Network', '本地网络', '區域網路', 'ローカルネットワーク', '로컬 네트워크', 'Réseau local', 'Lokales Netzwerk', 'Red local'),
  systemAudio: localized('System Audio Only', '仅系统录音', '僅系統音訊', 'システムオーディオのみ', '시스템 오디오만', 'Audio système uniquement', 'Nur Systemaudio', 'Solo audio del sistema'),
  homeKit: localized('Home', '家庭', '家庭', 'ホーム', '홈', 'Maison', 'Home', 'Casa'),
  appManagement: localized('App Management', 'App 管理', 'App 管理', 'アプリ管理', '앱 관리', 'Gestion des apps', 'App-Verwaltung', 'Gestión de apps'),
  developerTools: localized('Developer Tools', '开发者工具', '開發者工具', 'デベロッパツール', '개발자 도구', 'Outils de développement', 'Entwicklerwerkzeuge', 'Herramientas de desarrollo'),
  motion: localized('Motion & Fitness', '运动与健身', '動作與健身', 'モーションとフィットネス', '동작 및 피트니스', 'Mouvements et forme', 'Bewegung & Fitness', 'Actividad física'),
  passkeys: localized('Passkey Access', '通行密钥访问', '通行密鑰取用', 'パスキーへのアクセス', '패스키 접근', 'Accès aux clés d’accès', 'Passkey-Zugriff', 'Acceso a llaves de acceso'),
  remoteDesktop: localized('Remote Desktop', '远程桌面', '遠端桌面', 'リモートデスクトップ', '원격 데스크탑', 'Bureau à distance', 'Remote Desktop', 'Escritorio remoto'),
  pasteboard: localized('Pasteboard', '剪贴板', '剪貼板', 'クリップボード', '클립보드', 'Presse-papiers', 'Zwischenablage', 'Portapapeles'),
  appData: localized('App Data', 'App 数据', 'App 資料', 'アプリデータ', '앱 데이터', 'Données des apps', 'App-Daten', 'Datos de apps'),
  sensitiveContent: localized('Sensitive Content Warning', '敏感内容警告', '敏感內容警告', 'センシティブな内容の警告', '민감한 콘텐츠 경고', 'Avertissement de contenu sensible', 'Warnung vor sensiblen Inhalten', 'Aviso de contenido sensible'),
  privacySecurity: localized('Privacy & Security', '隐私与安全', '隱私權與安全性', 'プライバシーとセキュリティ', '개인정보 보호 및 보안', 'Confidentialité et sécurité', 'Datenschutz & Sicherheit', 'Privacidad y seguridad'),
  loginItems: localized('Login Items', '登录项', '登入項目', 'ログイン項目', '로그인 항목', 'Ouverture', 'Anmeldeobjekte', 'Ítems de inicio'),
  camera: localized('Camera', '摄像头', '相機', 'カメラ', '카메라', 'Caméra', 'Kamera', 'Cámara'),
  microphone: localized('Microphone', '麦克风', '麥克風', 'マイク', '마이크', 'Microphone', 'Mikrofon', 'Micrófono'),
  contacts: localized('Contacts', '联系人', '聯絡人', '連絡先', '연락처', 'Contacts', 'Kontakte', 'Contactos'),
  photos: localized('Photos', '照片', '照片', '写真', '사진', 'Photos', 'Fotos', 'Fotos'),
  photosAddOnly: localized('Add Photos Only', '仅添加照片', '僅新增照片', '写真の追加のみ', '사진 추가만', 'Ajout de photos uniquement', 'Nur Fotos hinzufügen', 'Solo añadir fotos'),
  calendars: localized('Calendars', '日历', '行事曆', 'カレンダー', '캘린더', 'Calendriers', 'Kalender', 'Calendarios'),
  calendarsWriteOnly: localized('Add Events Only', '仅添加日程', '僅新增行程', '予定の追加のみ', '이벤트 추가만', 'Ajout d’évènements uniquement', 'Nur Termine hinzufügen', 'Solo añadir eventos'),
  reminders: localized('Reminders', '提醒事项', '提醒事項', 'リマインダー', '미리 알림', 'Rappels', 'Erinnerungen', 'Recordatorios'),
  speechRecognition: localized('Speech Recognition', '语音识别', '語音辨識', '音声認識', '음성 인식', 'Reconnaissance vocale', 'Spracherkennung', 'Reconocimiento de voz'),
  location: localized('Location Services', '定位服务', '定位服務', '位置情報サービス', '위치 서비스', 'Localisation', 'Ortungsdienste', 'Localización'),
  bluetooth: localized('Bluetooth', '蓝牙', '藍牙', 'Bluetooth', 'Bluetooth', 'Bluetooth', 'Bluetooth', 'Bluetooth'),
  notifications: localized('Notifications', '通知', '通知', '通知', '알림', 'Notifications', 'Mitteilungen', 'Notificaciones'),
  focus: localized('Focus Status', '专注模式状态', '專注模式狀態', '集中モード状況', '집중 모드 상태', 'Statut de concentration', 'Fokusstatus', 'Estado de concentración'),
  mediaLibrary: localized('Media & Apple Music', '媒体与 Apple Music', '媒體與 Apple Music', 'メディアと Apple Music', '미디어 및 Apple Music', 'Médias et Apple Music', 'Medien & Apple Music', 'Contenido y Apple Music'),
  personalVoice: localized('Personal Voice', '个人声音', '個人聲音', 'パーソナルボイス', '개인 음성', 'Voix personnelle', 'Eigene Stimme', 'Voz personal'),
}

export type PermissionKind = 'screenRecording' | 'accessibility' | keyof typeof labels

export const feedback = {
  requesting: localized('Waiting…', '等待系统响应', '等待系統回應', '確認中', '대기 중', 'En attente', 'Warten …', 'Esperando'),
  denied: localized('Denied', '已拒绝', '已拒絕', '拒否済み', '거부됨', 'Refusé', 'Abgelehnt', 'Denegado'),
  limited: localized('Limited', '部分授权', '部分授權', '一部許可', '일부 허용', 'Accès limité', 'Eingeschränkt', 'Acceso limitado'),
  restricted: localized('Restricted', '受系统限制', '受系統限制', '制限あり', '제한됨', 'Accès restreint', 'Gesperrt', 'Restringido'),
  manual: localized('Check manually', '需手动确认', '需手動確認', '手動で確認', '직접 확인', 'À vérifier', 'Manuell prüfen', 'Comprobar manualmente'),
  settings: localized('Open Settings', '打开设置', '打開設定', '設定を開く', '설정 열기', 'Ouvrir les réglages', 'Einstellungen öffnen', 'Abrir ajustes'),
}
