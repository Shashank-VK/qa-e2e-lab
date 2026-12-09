import { test, expect } from '@playwright/test';
import { LoginPage } from '../pages/LoginPage';
import { TodoPage } from '../pages/TodoPage';

test('creates and persists a todo with a 250-character title', async ({ page }) => {
  const loginPage = new LoginPage(page);
  await loginPage.goto();
  await loginPage.loginAsSeededUser();

  const todoPage = new TodoPage(page);
  await todoPage.goto();

  const longTitle = 'long-title-' + 'A'.repeat(238);
  await todoPage.createTodo(longTitle);
  await todoPage.expectTodoVisible(longTitle);
});
