/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  theme: {
    extend: {
      colors: {
        brand: {
          primary: "#3730A3",
          primaryLight: "#E0E7FF",
          blue: "#1769D2",
          cyan: "#06B6D4",
          teal: "#0D9488",
          navy: "#17365D",
          bg: "#F5F9FE",
          paleBlue: "#E5F2FF",
          text: "#202B40",
          muted: "#647894",
          border: "#DCE6F2",
        },
      },
    },
  },
  plugins: [],
};
