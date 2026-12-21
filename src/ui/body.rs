//! The scrolling part of every screen, between the header and the key hints.
//!
//! A screen builds its content as a [`Column`]: rows you can select (tasks,
//! projects) with headings, notes and buttons between them. The column
//! remembers which child each row is, so the keyboard can bring the selected
//! row into view no matter what sits above it.

use gpui_kit::component::scroll::ScrollableElement as _;
use gpui_kit::component::v_flex;
use gpui_kit::*;

use super::MainView;

#[derive(Default)]
pub(super) struct Column {
    children: Vec<AnyElement>,
    /// For each selectable row, in order, its place among `children`.
    rows: Vec<usize>,
}

impl Column {
    /// A column that is one block of content, with nothing to select.
    pub(super) fn content(child: impl IntoElement) -> Self {
        let mut column = Self::default();
        column.push(child);
        column
    }

    /// A heading, note or button between the rows.
    pub(super) fn push(&mut self, child: impl IntoElement) {
        self.children.push(child.into_any_element());
    }

    /// The next selectable row. Row `n` is the `n`th one pushed, the same
    /// index the keyboard selection uses.
    pub(super) fn push_row(&mut self, row: impl IntoElement) {
        self.rows.push(self.children.len());
        self.push(row);
    }
}

impl MainView {
    /// Brings selectable row `row` into view when the screen next draws.
    pub(super) fn reveal_row(&mut self, row: usize) {
        self.reveal = Some(row);
    }

    /// Starts a screen at its top.
    pub(super) fn scroll_to_top(&mut self) {
        self.reveal = None;
        self.scroll.set_offset(Point::default());
    }

    /// Takes the room the header and hints leave, scrolls when the content
    /// is taller, and shows a scrollbar so it is clear there is more.
    pub(super) fn render_body(&mut self, id: &'static str, column: Column) -> Div {
        if let Some(&child) = self.reveal.take().and_then(|row| column.rows.get(row)) {
            self.scroll.scroll_to_item(child);
        }
        // The scrollbar sits on a wrapper, not on the scrolling column, so it
        // is not one of the column's children and the row positions hold.
        div()
            .relative()
            .flex_1()
            .min_h_0()
            .child(
                v_flex()
                    .id(id)
                    .size_full()
                    .overflow_y_scroll()
                    .track_scroll(&self.scroll)
                    .gap_1()
                    .children(column.children),
            )
            .vertical_scrollbar(&self.scroll)
    }
}
