// EN: ESLint configuration for the Cloud Functions codebase (TypeScript).
// TR: Cloud Functions kod tabanı için ESLint yapılandırması (TypeScript).
module.exports = {
  root: true,
  env: {
    es6: true,
    node: true,
  },
  extends: [
    "eslint:recommended",
    "plugin:@typescript-eslint/recommended",
  ],
  parser: "@typescript-eslint/parser",
  parserOptions: {
    project: ["tsconfig.json"],
    sourceType: "module",
  },
  ignorePatterns: ["lib/**", "node_modules/**"],
  plugins: ["@typescript-eslint"],
  rules: {
    "@typescript-eslint/no-unused-vars": "warn",
  },
};
