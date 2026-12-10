import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'blocks.dart';
import 'button_views.dart';
import 'field_views.dart';
import 'link_views.dart';
import 'message_views.dart';
import 'mfa_views.dart';
import 'signup_views.dart';

/// One block, as its kind draws it.
class BlockView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const BlockView(this.block, this.blockContext, {super.key});

  /// The block.
  final Block block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;
    final perform = blockContext.perform;

    return switch (block) {
      final FieldBlock block => FieldView(block, blockContext),
      final ButtonBlock block => ButtonView(theme, block, perform),
      LinksBlock(:final links) => LinksView(theme, links, perform),
      DividerBlock(:final text) => DividerView(theme, text),
      final ProvidersBlock block => ProvidersView(theme, block, perform),
      final FootnoteBlock block => FootnoteView(theme, block, perform),
      ParagraphBlock(:final text) => ParagraphView(theme, text),
      final DisclosureBlock block => DisclosureView(
        block,
        blockContext,
        column: (blocks) => BlockColumn(blocks, blockContext),
      ),
      final SignupFieldBlock block => SignupFieldView(block, blockContext),
      final PairBlock block => PairView(block, blockContext),
      final ErrorSummaryBlock block => ErrorSummaryView(block, blockContext),
      final SummaryBlock block => SummaryView(theme, block),
      final WhoLineBlock block => WhoLineView(theme, block, perform),
      ConsentBlock(:final text) => ConsentView(theme, text),
      ActionsBlock(:final buttons) => ActionsView(buttons, blockContext),
      final MethodRowsBlock block => MethodRowsView(block, blockContext),
      final CopyBoxBlock block => CopyBoxView(block, blockContext),
      final CodeGridBlock block => CodeGridView(block, blockContext),
      final GroupBlock block => GroupView(
        block,
        blockContext,
        blockView: (inner) => BlockView(inner, blockContext),
      ),
      StepBlock(:final number, :final title) => StepView(theme, number, title),
      NoticeBlock(:final message) => AlertView(theme, message),
    };
  }
}

/// Blocks in a column, the theme's field gap between them: the one place,
/// with the screen's own spacing, that spaces blocks one under another.
class BlockColumn extends StatelessWidget {
  /// [blocks] drawn in [blockContext].
  const BlockColumn(this.blocks, this.blockContext, {super.key});

  /// The blocks.
  final List<Block> blocks;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final gap = blockContext.theme.metrics.spacing.fieldGap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, block) in blocks.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : gap),
            child: BlockView(block, blockContext),
          ),
      ],
    );
  }
}
