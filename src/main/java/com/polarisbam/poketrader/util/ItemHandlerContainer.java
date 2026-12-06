package com.polarisbam.poketrader.util;

import net.minecraft.world.Container;
import net.minecraft.world.entity.player.Player;
import net.minecraft.world.item.ItemStack;
import net.neoforged.neoforge.items.IItemHandler;

/**
 * 把 {@link IItemHandler} 适配成原版 {@link Container}，方便 {@code Slot} 直接使用。
 * <p>
 * 只做最小实现：槽位数、读、写、标记变动，其余按原版语义给默认行为。
 */
public class ItemHandlerContainer implements Container {

    private final IItemHandler handler;
    private final Runnable onChanged;

    public ItemHandlerContainer(IItemHandler handler, Runnable onChanged) {
        this.handler = handler;
        this.onChanged = onChanged;
    }

    @Override
    public int getContainerSize() {
        return handler.getSlots();
    }

    @Override
    public boolean isEmpty() {
        for (int i = 0; i < handler.getSlots(); i++) {
            if (!handler.getStackInSlot(i).isEmpty()) {
                return false;
            }
        }
        return true;
    }

    @Override
    public ItemStack getItem(int slot) {
        return slot >= 0 && slot < handler.getSlots() ? handler.getStackInSlot(slot) : ItemStack.EMPTY;
    }

    @Override
    public ItemStack removeItem(int slot, int amount) {
        ItemStack extracted = handler.extractItem(slot, amount, false);
        if (!extracted.isEmpty()) {
            onChanged.run();
        }
        return extracted;
    }

    @Override
    public ItemStack removeItemNoUpdate(int slot) {
        return handler.extractItem(slot, handler.getStackInSlot(slot).getCount(), false);
    }

    @Override
    public void setItem(int slot, ItemStack stack) {
        // 先清空再写入，避免 insertItem 的叠加逻辑把数据搞乱
        handler.extractItem(slot, Integer.MAX_VALUE, false);
        if (!stack.isEmpty()) {
            handler.insertItem(slot, stack, false);
        }
        onChanged.run();
    }

    @Override
    public void setChanged() {
        onChanged.run();
    }

    @Override
    public boolean stillValid(Player player) {
        return true;
    }

    @Override
    public void clearContent() {
        for (int i = 0; i < handler.getSlots(); i++) {
            handler.extractItem(i, Integer.MAX_VALUE, false);
        }
        onChanged.run();
    }
}
