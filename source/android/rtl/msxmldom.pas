{**********************************************************}
{                                                          }
{     D6 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/tony2u/d6studio                   }
{                                                          }
{**********************************************************}

unit msxmldom;

{ Delphi 7's unit of the MSXML DOM vendor, which a form with a TXMLDocument names: on Android XMLDoc reads and writes
  its documents itself, as MSXML does, and there is no vendor to register. SMSXML is the vendor's name a form
  stores. }

interface

const
  SMSXML = 'MSXML';

implementation

end.
