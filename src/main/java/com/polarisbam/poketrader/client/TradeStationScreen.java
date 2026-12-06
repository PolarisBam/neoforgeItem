package com.polarisbam.poketrader.client;

import com.polarisbam.poketrader.menu.TradeStationMenu;
import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.screens.inventory.AbstractContainerScreen;
import net.minecraft.network.chat.Component;
import net.minecraft.world.entity.player.Inventory;

/**
 * 交易台界面。
 * <p>
 * 骨架阶段不依赖贴图：面板、槽位底、进度条都用纯色块绘制，先保证交互可用。
 * 后续换成正式 GUI 贴图时，把 {@link #renderBg} 里的 fill 换成 blit 即可。
 */
public class TradeStationScreen extends AbstractContainerScreen<TradeStationMenu> {

    private static final int COLOR_PANEL = 0xFFC6C6C6;
    private static final int COLOR_SLOT = 0xFF8B8B8B;
    private static final int COLOR_SLOT_INNER = 0xFF373737;
    private static final int COLOR_BAR_BG = 0xFF545454;
    private static final int COLOR_BAR_FG = 0xFF7ED957;

    private static final int BAR_X = 84;
    private static final int BAR_Y = 38;
    private static final int BAR_W = 26;
    private static final int BAR_H = 10;

    public TradeStationScreen(TradeStationMenu menu, Inventory playerInventory, Component title) {
        super(menu, playerInventory, title);
        this.imageWidth = TradeStationMenu.IMAGE_WIDTH;
        this.imageHeight = TradeStationMenu.IMAGE_HEIGHT;
    }

    @Override
    protected void init() {
        super.init();
        this.titleLabelX = 8;
        this.titleLabelY = 6;
        this.inventoryLabelX = 8;
        this.inventoryLabelY = 72;
    }

    @Override
    public void render(GuiGraphics graphics, int mouseX, int mouseY, float partialTick) {
        super.render(graphics, mouseX, mouseY, partialTick);
        renderTooltip(graphics, mouseX, mouseY);
    }

    @Override
    protected void renderBg(GuiGraphics graphics, float partialTick, int mouseX, int mouseY) {
        int x = leftPos;
        int y = topPos;

        // 面板
        graphics.fill(x, y, x + imageWidth, y + imageHeight, COLOR_PANEL);

        // 三个功能槽的底
        drawSlotFrame(graphics, x + TradeStationMenu.SLOT_X_BALL, y + TradeStationMenu.SLOT_Y);
        drawSlotFrame(graphics, x + TradeStationMenu.SLOT_X_INPUT, y + TradeStationMenu.SLOT_Y);
        drawSlotFrame(graphics, x + TradeStationMenu.SLOT_X_OUTPUT, y + TradeStationMenu.SLOT_Y);

        // 进度条
        int barX = x + BAR_X;
        int barY = y + BAR_Y;
        graphics.fill(barX, barY, barX + BAR_W, barY + BAR_H, COLOR_BAR_BG);

        int progress = menu.getData().get(com.polarisbam.poketrader.blockentity.TradeStationBlockEntity.DATA_PROGRESS);
        int max = Math.max(1, menu.getData().get(com.polarisbam.poketrader.blockentity.TradeStationBlockEntity.DATA_MAX_PROGRESS));
        int filled = Math.min(BAR_W, (int) ((long) BAR_W * progress / max));
        if (filled > 0) {
            graphics.fill(barX, barY, barX + filled, barY + BAR_H, COLOR_BAR_FG);
        }
    }

    private void drawSlotFrame(GuiGraphics graphics, int x, int y) {
        // 外框占 18x18，内凹 16x16
        graphics.fill(x - 1, y - 1, x + 17, y + 17, COLOR_SLOT);
        graphics.fill(x, y, x + 16, y + 16, COLOR_SLOT_INNER);
    }
}
