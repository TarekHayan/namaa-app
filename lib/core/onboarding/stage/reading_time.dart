/// Flutter does not tell when a screen reader has read [sentence], so a wait by
/// its length stands in for that.
Duration readingTime(String sentence) =>
    Duration(milliseconds: 1200 + 100 * sentence.length);
