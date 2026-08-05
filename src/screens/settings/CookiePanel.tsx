import { useCallback, useEffect, useMemo, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { useConnectorStore } from '@/store/useConnectorStore'
import { logLocal } from '@/store/useLogStore'
import type { CookieStatus } from '@/types/domain'
import screen from '../Screen.module.css'
import styles from './CookiePanel.module.css'

export function CookiePanel() {
  const connectors = useConnectorStore((s) => s.connectors)
  const [status, setStatus] = useState<CookieStatus>({})
  const [editing, setEditing] = useState('')
  const [value, setValue] = useState('')

  const needCookie = useMemo(
    () => connectors.filter((c) => c.requiresCookie || c.requiresAuthToken),
    [connectors]
  )

  const refresh = useCallback(async () => {
    try {
      setStatus(await getApi().getCookieStatus())
    } catch (e) {
      logLocal(errorOf(e), 'warn')
    }
  }, [])

  useEffect(() => {
    void refresh()
  }, [refresh])

  const save = async (siteId: string) => {
    const res = await getApi().setCookie(siteId, value)
    logLocal(isOk(res) ? `Đã lưu cookie cho ${siteId}.` : errorOf(res), isOk(res) ? 'success' : 'error')
    setEditing('')
    setValue('')
    void refresh()
  }

  const extract = async (domain: string, siteId: string) => {
    logLocal(`Mở cửa sổ đăng nhập cho ${siteId}…`)
    const res = await getApi().extractCloudflareCookie(domain)
    if (!isOk(res)) {
      logLocal(errorOf(res, 'Không lấy được cookie.'), 'error')
      return
    }
    logLocal(`Đã lấy ${res.cookies.length} cookie từ ${siteId}.`, 'success')
    void refresh()
  }

  return (
    <section className={screen.panel}>
      <div className={screen.sectionTitle}>
        <Icon name="cookie" size={17} /> Cookie theo site
      </div>
      <p className={screen.hint}>
        Chỉ site khai <code>requiresCookie</code> mới được gửi cookie khi nạp truyện. “Lấy tự động” mở
        cửa sổ thật để vượt Cloudflare / đăng nhập rồi hút cookie ra.
      </p>

      <div className={styles.list}>
        {needCookie.map((c) => {
          const len = status[c.id]
          const has = typeof len === 'number' && len > 0
          return (
            <div key={c.id} className={styles.row}>
              <span className={styles.name}>{c.label}</span>
              <span className={has ? styles.ok : styles.none}>
                {has ? `${len} ký tự` : 'chưa có'}
              </span>
              <Button small icon="bolt" onClick={() => void extract(c.domain, c.id)}>
                Lấy tự động
              </Button>
              <Button
                small
                icon="edit"
                onClick={() => {
                  setEditing(editing === c.id ? '' : c.id)
                  setValue('')
                }}
              >
                Dán tay
              </Button>
              {has && (
                <Button
                  small
                  variant="danger"
                  icon="delete"
                  onClick={() => void getApi().deleteCookie(c.id).then(refresh)}
                />
              )}
              {editing === c.id && (
                <div className={styles.editor}>
                  <input
                    className={screen.input}
                    placeholder="cf_clearance=…; other=…"
                    value={value}
                    onChange={(e) => setValue(e.target.value)}
                  />
                  <Button small variant="primary" onClick={() => void save(c.id)} disabled={!value.trim()}>
                    Lưu
                  </Button>
                </div>
              )}
            </div>
          )
        })}
      </div>
    </section>
  )
}
