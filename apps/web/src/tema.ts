// Tema do painel (visual Órbita com as cores Oceano): cores, fonte, raios e padrões dos componentes do Mantine.

import { createTheme, type MantineColorsTuple } from '@mantine/core'

// Azul das ações; o tom 6 é o azul da marca (#1f6feb).
const oceano: MantineColorsTuple = [
  '#e7f6ff',
  '#cceaff',
  '#a2d2ff',
  '#73b6ff',
  '#4b9aff',
  '#3483ff',
  '#1f6feb',
  '#0052cc',
  '#003bb5',
  '#00229d',
]

// Turquesa que forma o degradê com o azul da marca (#12b5a5).
const turquesa: MantineColorsTuple = [
  '#e7faf6',
  '#cdf1ea',
  '#a0e0d5',
  '#6ccbbe',
  '#37b4a6',
  '#0f9e90',
  '#0b8a7e',
  '#007164',
  '#005c51',
  '#00483e',
]

// Tons do modo escuro: 0 é o texto, 2 o texto fraco, 4 e 5 as bordas, 6 os campos e 7 os cartões.
const escuro: MantineColorsTuple = [
  '#edf0f7',
  '#c3d0dc',
  '#84a4b3',
  '#5f7f8e',
  '#1e444e',
  '#183846',
  '#16273c',
  '#132036',
  '#0c1b21',
  '#080f1d',
]

export const tema = createTheme({
  primaryColor: 'oceano',
  primaryShade: { light: 6, dark: 5 },
  autoContrast: true,
  black: '#131e35',
  colors: { oceano, turquesa, dark: escuro },
  fontFamily: 'Sora, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif',
  fontFamilyMonospace: 'ui-monospace, SFMono-Regular, Menlo, Consolas, monospace',
  headings: { fontFamily: 'Sora, system-ui, sans-serif', fontWeight: '800' },
  defaultRadius: 'md',
  radius: { xs: '8px', sm: '12px', md: '16px', lg: '28px', xl: '999px' },
  components: {
    Button: { defaultProps: { radius: 'xl' } },
    ActionIcon: { defaultProps: { radius: 'xl' } },
    Anchor: { defaultProps: { c: 'oceano' } },
    Badge: { defaultProps: { radius: 'xl', size: 'lg' }, styles: { root: { textTransform: 'none', fontWeight: 600 } } },
    Paper: { defaultProps: { radius: 'lg' } },
    Modal: { defaultProps: { radius: 'lg', padding: 'lg' } },
    Alert: { defaultProps: { radius: 'md' } },
  },
})
