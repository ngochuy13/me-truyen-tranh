import { useEffect, useState } from 'react'
import { errorOf, getApi, isOk } from '@/api/client'
import { Button } from '@/components/common/Button'
import { Icon } from '@/components/common/Icon'
import { logLocal } from '@/store/useLogStore'
import type { AuthSession } from '@/types/domain'
import screen from '../Screen.module.css'

export function AccountPanel() {
  const [session, setSession] = useState<AuthSession | null>(null)
  const [busy, setBusy] = useState(false)

  const refresh = () => {
    void getApi()
      .getAuthSession()
      .then(setSession)
      .catch((e) => logLocal(errorOf(e), 'warn'))
  }

  useEffect(refresh, [])

  const login = async () => {
    setBusy(true)
    try {
      const res = await getApi().loginGoogle()
      if (isOk(res)) {
        setSession(res.session)
        logLocal(`Đăng nhập: ${res.session.email}`, 'success')
      } else {
        logLocal(errorOf(res, 'Đăng nhập thất bại.'), 'error')
      }
    } finally {
      setBusy(false)
    }
  }

  const logout = async () => {
    await getApi().logout()
    setSession(null)
    logLocal('Đã đăng xuất.', 'info')
  }

  return (
    <section className={screen.panel}>
      <div className={screen.sectionTitle}>
        <Icon name="account_circle" size={17} /> Tài khoản
      </div>

      {session?.email ? (
        <>
          <div className={screen.label}>{session.email}</div>
          <div className={screen.hint}>
            Hạng: <b>{session.userType}</b>
            {typeof session.remainingTokens === 'number' && ` · còn ${session.remainingTokens} credit`}
          </div>
          <div className={screen.row} style={{ marginTop: 10 }}>
            <Button icon="refresh" small onClick={refresh}>
              Làm mới
            </Button>
            <Button icon="logout" small variant="danger" onClick={() => void logout()}>
              Đăng xuất
            </Button>
          </div>
        </>
      ) : (
        <>
          <p className={screen.hint}>
            Đăng nhập Google (OAuth PKCE qua Supabase). Cửa sổ đăng nhập mở ở trình duyệt hệ thống,
            app nhận callback qua server loopback 127.0.0.1.
          </p>
          <Button variant="primary" icon="login" onClick={() => void login()} disabled={busy}>
            {busy ? 'Đang mở trình duyệt…' : 'Đăng nhập Google'}
          </Button>
        </>
      )}
    </section>
  )
}
