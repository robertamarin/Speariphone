import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// Deployed at https://robertamarin.github.io/Spearo/
export default defineConfig({
  plugins: [react()],
  base: '/Spearo/',
})
