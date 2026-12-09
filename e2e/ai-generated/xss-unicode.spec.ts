import { test, expect } from '@playwright/test';
import { LoginPage } from '../pages/LoginPage';
import { TodoPage } from '../pages/TodoPage';

test('escapes HTML script tags and preserves unicode in todo title', async ({ page }) => {
  const loginPage = new LoginPage(page);
  await loginPage.goto();
  await loginPage.loginAsSeededUser();

  const todoPage = new TodoPage(page);
  await todoPage.goto();

  const xssTitle = 'xss-unicode-<script>alert("xss")</script> 🚀 Unicode & HTML test';
  await todoPage.createTodo(xssTitle);
  await todoPage.expectTodoVisible(xssTitle);
});
