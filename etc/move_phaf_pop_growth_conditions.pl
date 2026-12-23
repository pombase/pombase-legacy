#!/usr/bin/env perl

# find FYPO terms in PHAF files that end in "low temperature" or "high
# temperature", replace the term then add the temperature as a
# condition

use strict;
use warnings;
use Carp;
use feature ':5.10';

my %parent_map = (
  'FYPO:0003903' => 'FYPO:0009007',   # loss of viability at low temperature => "decreased vegetative cell population viability"
  'FYPO:0001387' => 'FYPO:0009007',   # loss of viability at high temperature => "decreased vegetative cell population viability"
  'FYPO:0002141' => 'FYPO:0001357',   # normal cell population growth at low temperature
  'FYPO:0000674' => 'FYPO:0001357',   # normal cell population growth at high temperature
  'FYPO:0005369' => 'FYPO:0001575',   # abolished cell population growth at low temperature
  'FYPO:0004481' => 'FYPO:0001575',   # abolished cell population growth at high temperature
  'FYPO:0000080' => 'FYPO:0001355',   # decreased cell population growth at low temperature
  'FYPO:0000082' => 'FYPO:0001355',   # decreased cell population growth at high temperature
  'FYPO:0005260' => 'FYPO:0004557',   # increased cell population growth at low temperature
  'FYPO:0005258' => 'FYPO:0004557',   # increased cell population growth at high temperature
);

my %name_map = (
  'FYPO:0003903' => 'loss of viability at low temperature',
  'FYPO:0001387' => 'loss of viability at high temperature',
  'FYPO:0002141' => 'normal cell population growth at low temperature',
  'FYPO:0000674' => 'normal cell population growth at high temperature',
  'FYPO:0005369' => 'abolished cell population growth at low temperature',
  'FYPO:0004481' => 'abolished cell population growth at high temperature',
  'FYPO:0000080' => 'decreased cell population growth at low temperature',
  'FYPO:0000082' => 'decreased cell population growth at high temperature',
  'FYPO:0005260' => 'increased cell population growth at low temperature',
  'FYPO:0005258' => 'increased cell population growth at high temperature',
  'FYPO:0001355' => 'decreased vegetative cell population growth',
  'FYPO:0001357' => 'normal vegetative cell population growth',
  'FYPO:0001575' => 'abolished vegetative cell population growth',
  'FYPO:0004557' => 'increased vegetative cell population growth',
  'FYPO:0009007' => 'decreased vegetative cell population viability',
);

my %condition_terms = (
  'low temperature' => 'FYECO:0000006',
  'high temperature' => 'FYECO:0000004',
);


my $update_count = 0;

LINE: while (defined (my $line = <>)) {
  chomp $line;

  my ($gene_id, $fypo_id, $allele_description, $expression,
      $parental_strain, $strain_background, $genotype, $gene_name,
      $allele_name, $allele_synonym, $allele_type, $evidence,
      $conditions, $penetrance, $severity, $extension, $reference,
      $taxon,
      $date,
      $ploidy) = split /\t/, $line;

  if (!$fypo_id) {
    print "$line\n";
    next LINE;
  }

  if (!exists $parent_map{$fypo_id}) {
    print "$line\n";
    next LINE;
  }

  $conditions =~ s/^\s+//;
  $conditions =~ s/\s+$//;

  my $parent_id = $parent_map{$fypo_id};

  if (defined $parent_id) {
    my $parent_name = $name_map{$parent_id};

    my @current_conditions =
      map {
        s/\(.*\)//;
        $_;
      }
      split /,/, $conditions;

    my $name = $name_map{$fypo_id} // die;

    if (my $name_cond = $name =~ /at ((low|high) temperature)/) {
      my $name_cond_part = $1;
      my $name_cond_id = $condition_terms{$name_cond_part};

      if (grep { $_ eq $name_cond_id } @current_conditions) {
#        warn qq|"$name" annotation already has condition "$name_cond_part", changed name to "$parent_name"\n|;
      } else {
#        warn qq|adding "$name_cond_part" to "$name", changed name to "$parent_name"\n|;

        if (length $conditions > 0) {
          $conditions = $conditions .= ",$name_cond_id";
        } else {
          $conditions = $name_cond_id;
        }
      }

      $fypo_id = $parent_id;

      $line = join "\t", ($gene_id, $fypo_id, $allele_description, $expression,
      $parental_strain, $strain_background, $genotype, $gene_name,
      $allele_name, $allele_synonym, $allele_type, $evidence,
      $conditions, $penetrance, $severity, $extension, $reference,
      $taxon,
      $date,
      $ploidy);

      $line .= "\n";

      $update_count++;
    } else {
      die "no match for $name\n";
    }
  } else {
    warn "no parent for $fypo_id";
  }

  print $line;
}

warn "updated: $update_count\n";

