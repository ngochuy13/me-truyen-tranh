import { create } from 'zustand'
import { errorOf, getApi } from '@/api/client'
import type { ConnectorInfo } from '@/types/domain'

interface ConnectorState {
  connectors: ConnectorInfo[]
  loading: boolean
  error: string
  load: () => Promise<void>
}

export const useConnectorStore = create<ConnectorState>((set) => ({
  connectors: [],
  loading: false,
  error: '',
  load: async () => {
    set({ loading: true, error: '' })
    try {
      const connectors = await getApi().listConnectors()
      set({ connectors, loading: false })
    } catch (e) {
      set({ error: errorOf(e, 'Không nạp được danh sách site.'), loading: false })
    }
  },
}))

export function findConnector(connectors: ConnectorInfo[], siteId: string): ConnectorInfo | undefined {
  return connectors.find((c) => c.id === siteId)
}

/** Icon do main trả về là đường dẫn tuyệt đối trong asar → không load được từ renderer. */
export function connectorIconSrc(siteId: string): string {
  return `./data/site-icons/${siteId}.png`
}
